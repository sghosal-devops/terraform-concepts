"""
Feature: Event Object
Demonstrates how to detect trigger source and parse event data.
"""


def detect_trigger(event):
    if "Records" in event:
        first_record = event["Records"][0]
        if "s3" in first_record:
            return "S3"
        if "Sns" in first_record:
            return "SNS"
        if first_record.get("eventSource") == "aws:sqs":
            return "SQS"
    if "httpMethod" in event:
        return "API_GATEWAY_REST"
    if "requestContext" in event and "http" in event.get("requestContext", {}):
        return "FUNCTION_URL_OR_API_GW_HTTP"
    if "source" in event and "detail-type" in event:
        return "EVENTBRIDGE"
    if "source" in event and event.get("source") == "aws.events":
        return "CLOUDWATCH_EVENTS"
    return "MANUAL_INVOKE"


def parse_event(event, trigger_source):
    if trigger_source == "S3":
        record = event["Records"][0]["s3"]
        return {"bucket": record["bucket"]["name"], "key": record["object"]["key"]}

    if trigger_source == "SQS":
        return {
            "messages": [{"id": r["messageId"], "body": r["body"]} for r in event["Records"]],
            "count": len(event["Records"])
        }

    if trigger_source in ("API_GATEWAY_REST", "FUNCTION_URL_OR_API_GW_HTTP"):
        return {
            "method": event.get("httpMethod") or event.get("requestContext", {}).get("http", {}).get("method"),
            "path": event.get("path") or event.get("rawPath"),
            "query_params": event.get("queryStringParameters"),
            "body": event.get("body")
        }

    if trigger_source == "EVENTBRIDGE":
        return {"source": event.get("source"), "detail_type": event.get("detail-type"), "detail": event.get("detail")}

    return event
