"""
Feature: Environment Variables

Set in Terraform under environment { variables = { ... } }
Always strings — parse to int/bool as needed in code.
Never put secrets directly — use SSM Parameter Store or Secrets Manager.
"""

import os


def run():
    return {
        "feature": "env_vars",
        "APP_ENV": os.environ.get("APP_ENV", "unknown"),
        "DB_HOST": os.environ.get("DB_HOST", "not-set"),
        "MAX_RETRIES": int(os.environ.get("MAX_RETRIES", "1")),        # string → int
        "FEATURE_FLAG": os.environ.get("FEATURE_FLAG", "false") == "true",  # string → bool
        "tip": "Env vars are always strings. Parse them to the right type in code."
    }
