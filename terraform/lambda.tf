# =============================================================================
# LAMBDA FUNCTION
# =============================================================================

# -----------------------------------------------------------------------------
# PACKAGING - zip the source code
# archive_file reads src/ folder and creates the zip automatically.
# source_code_hash ensures Terraform only redeploys when code actually changes.
# -----------------------------------------------------------------------------
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../src"
  output_path = "${path.module}/../builds/lambda.zip"
}

# -----------------------------------------------------------------------------
# CLOUDWATCH LOG GROUP
# Created explicitly so Terraform manages its lifecycle + retention policy.
# -----------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "lambda_logs" {
  name              = "/aws/lambda/${var.function_name}"
  retention_in_days = 7

  tags = {
    Project = var.function_name
  }
}

# -----------------------------------------------------------------------------
# LAMBDA FUNCTION
# publish = true: every terraform apply creates an immutable numbered version
# This is required for aliases to point to stable versions (not just $LATEST)
# -----------------------------------------------------------------------------
resource "aws_lambda_function" "main" {
  function_name    = var.function_name
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  runtime          = var.runtime   # python3.12
  handler          = var.handler   # handler.handler = handler.py -> handler()
  role             = aws_iam_role.lambda_exec.arn
  memory_size      = var.memory_size  # 128 MB — CPU scales proportionally
  timeout          = var.timeout      # 30 seconds max execution time
  architectures    = ["x86_64"]
  publish          = true  # creates a new version on every deploy

  ephemeral_storage {
    size = 512  # /tmp directory size in MB
  }

  environment {
    variables = {
      APP_ENV       = var.app_env
      FUNCTION_NAME = var.function_name
      DB_HOST       = "db.example.com"  # use SSM Parameter Store in real projects
      MAX_RETRIES   = "3"               # env vars are always strings
      FEATURE_FLAG  = "true"
    }
  }

  depends_on = [
    aws_cloudwatch_log_group.lambda_logs,
    aws_iam_role_policy_attachment.lambda_cloudwatch
  ]

  tags = {
    Project     = var.function_name
    Environment = var.app_env
  }
}

# -----------------------------------------------------------------------------
# LAMBDA ALIAS - "live"
# Standard pattern: all callers (Function URL, API Gateway, etc.) use the alias.
# To deploy a new version: update function_version here and apply.
# aws_lambda_function.main.version gives the latest published version number.
# -----------------------------------------------------------------------------
resource "aws_lambda_alias" "live" {
  name             = "live"
  description      = "Live alias — all traffic routes through here"
  function_name    = aws_lambda_function.main.function_name
  function_version = aws_lambda_function.main.version  # latest published version
}

resource "aws_lambda_function_url" "main" {
  function_name      = aws_lambda_function.main.function_name
  authorization_type = "NONE"
}

resource "aws_lambda_permission" "allow_public_url" {
  statement_id           = "AllowPublicFunctionURL"
  action                 = "lambda:InvokeFunctionUrl"
  function_name          = aws_lambda_function.main.function_name
  principal              = "*"
  function_url_auth_type = "NONE"
}

resource "aws_lambda_permission" "allow_public_invoke" {
  statement_id  = "AllowPublicInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.main.function_name
  principal     = "*"
}
