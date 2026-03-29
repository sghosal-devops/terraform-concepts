"""
AWS Lambda Handler - Event Object Deep Dive

The event object is the INPUT to your Lambda function.
Its shape/structure depends entirely on WHAT triggered the Lambda.

- Manual invoke / test:     whatever JSON you pass
- API Gateway / Func URL:   has httpMethod, path, headers, body, queryStringParameters
- S3:                       has Records[].s3.bucket, Records[].s3.object
- SQS:                      has Records[].body, Records[].messageId
- EventBridge/CloudWatch:   has source, detail-type, detail
- SNS:                      has Records[].Sns.Message
"""

import json
import logging
import os

logger = logging.getLogger()
logger.setLevel(logging.INFO)


def handler(event, context):

    # -----------------------------------------------------------------------
    # CONTEXT OBJECT - Lambda runtime metadata (always same regardless of trigger)
    # -----------------------------------------------------------------------
    logger.info("=== CONTEXT INFO ===")
    logger.info("Function name    : %s", context.function_name)
    logger.info("Function version : %s", context.function_version)
    logger.info("Memory limit MB  : %s", context.memory_limit_in_mb)
    logger.info("Time remaining ms: %s", context.get_remaining_time_in_millis())
    logger.info("Request ID       : %s", context.aws_request_id)
    logger.info("Log group        : %s", context.log_group_name)
    logger.info("Log stream       : %s", context.log_stream_name)

    # -----------------------------------------------------------------------
    # ENVIRONMENT VARIABLES
    # -----------------------------------------------------------------------
    app_env      = os.environ.get("APP_ENV", "unknown")
    db_host      = os.environ.get("DB_HOST", "not-set")
    max_retries  = int(os.environ.get("MAX_RETRIES", "1"))
    feature_flag = os.environ.get("FEATURE_FLAG", "false") == "true"

    logger.info("=== ENV VARS ===")
    logger.info("APP_ENV: %s | DB_HOST: %s | MAX_RETRIES: %s | FEATURE_FLAG: %s",
                app_env, db_host, max_retries, feature_flag)

    # -----------------------------------------------------------------------
    # EVENT OBJECT - detect trigger source and parse accordingly
    # -----------------------------------------------------------------------
    logger.info("=== EVENT OBJECT ===")
    logger.info("Raw event: %s", json.dumps(event))

    # detect what triggered this Lambda based on event structure
    trigger_source = detect_trigger(event)
    logger.info("Detected trigger: %s", trigger_source)

    # parse the event based on trigger type
    parsed = parse_event(event, trigger_source)
    logger.info("Parsed data: %s", json.dumps(parsed))

    # build response — for Function URL and API Gateway, statusCode + body is required
    # for other triggers (S3, SQS) the return value is ignored by AWS
    response_body = {
        "message": "Hello from Lambda Function URL!",
        "trigger_source": trigger_source,
        "parsed_data": parsed,
        "function_version": context.function_version,
        "request_id": context.aws_request_id
    }

    return {
        "statusCode": 200,
        "headers": {
            "Content-Type": "application/json"
        },
        "body": json.dumps(response_body)
    }


def detect_trigger(event):
    """
    Identify what triggered this Lambda by inspecting the event structure.
    Each AWS service sends a uniquely shaped event.
    """
    if "Records" in event:
        first_record = event["Records"][0]
        if "s3" in first_record:
            return "S3"
        if "Sns" in first_record:
            return "SNS"
        if "body" in first_record and "eventSource" in first_record:
            if first_record.get("eventSource") == "aws:sqs":
                return "SQS"

    if "httpMethod" in event:
        return "API_GATEWAY_REST"

    if "requestContext" in event and "http" in event.get("requestContext", {}):
        return "FUNCTION_URL_OR_API_GW_HTTP"

    if "source" in event and "detail-type" in event:
        return "EVENTBRIDGE"

    if "source" in event and source == "aws.events":
        return "CLOUDWATCH_EVENTS"

    # manual invoke or test event
    return "MANUAL_INVOKE"


def parse_event(event, trigger_source):
    """
    Extract the meaningful data from the event based on trigger type.
    This is what your business logic would actually work with.
    """
    if trigger_source == "S3":
        record = event["Records"][0]["s3"]
        return {
            "bucket": record["bucket"]["name"],
            "key": record["object"]["key"],
            "size": record["object"].get("size")
        }

    if trigger_source == "SQS":
        # SQS can batch multiple messages in one invocation
        messages = []
        for record in event["Records"]:
            messages.append({
                "message_id": record["messageId"],
                "body": record["body"]
            })
        return {"messages": messages, "count": len(messages)}

    if trigger_source in ("API_GATEWAY_REST", "FUNCTION_URL_OR_API_GW_HTTP"):
        return {
            "method": event.get("httpMethod") or event.get("requestContext", {}).get("http", {}).get("method"),
            "path": event.get("path") or event.get("rawPath"),
            "query_params": event.get("queryStringParameters"),
            "body": event.get("body")
        }

    if trigger_source == "EVENTBRIDGE":
        return {
            "source": event.get("source"),
            "detail_type": event.get("detail-type"),
            "detail": event.get("detail")
        }

    # manual invoke — just return the raw event as-is
    return event
