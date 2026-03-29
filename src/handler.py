"""
AWS Lambda Handler — Entry Point

Routes to feature-specific modules based on the 'feature' key in the event.
Each feature is isolated in src/features/ for clarity.

Usage:
  {"feature": "cold_start"}   → demonstrates cold/hot start
  {"feature": "env_vars"}     → demonstrates environment variables
  {"feature": "event_object"} → demonstrates event parsing
  {}                          → returns context info by default
"""

import json
import logging

from features.cold_start import run as cold_start
from features.env_vars import run as env_vars
from features.event_object import detect_trigger, parse_event
from features.general_config import run as general_config

logger = logging.getLogger()
logger.setLevel(logging.INFO)


def handler(event, context):
    logger.info("Event: %s", json.dumps(event))

    feature = event.get("feature", "default")

    if feature == "cold_start":
        result = cold_start(context)

    elif feature == "env_vars":
        result = env_vars()

    elif feature == "general_config":
        result = general_config(context)

    elif feature == "event_object":
        trigger = detect_trigger(event)
        result = {
            "feature": "event_object",
            "trigger_source": trigger,
            "parsed_data": parse_event(event, trigger)
        }

    else:
        # default — show context info
        result = {
            "feature": "context_info",
            "function_name": context.function_name,
            "function_version": context.function_version,
            "memory_mb": context.memory_limit_in_mb,
            "remaining_ms": context.get_remaining_time_in_millis(),
            "request_id": context.aws_request_id,
            "log_group": context.log_group_name
        }

    logger.info("Result: %s", json.dumps(result))

    return {
        "statusCode": 200,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(result)
    }
