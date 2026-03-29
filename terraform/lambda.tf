# =============================================================================
# LAMBDA FUNCTION
# =============================================================================

# -----------------------------------------------------------------------------
# PACKAGING - zip the source code
# Terraform needs to upload your code as a .zip file to AWS.
# archive_file reads your src/ folder and creates the zip automatically.
# Every time you change handler.py, Terraform detects the change via
# output_file_mode and re-deploys.
# -----------------------------------------------------------------------------
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../src"  # path.module = terraform/ directory
  output_path = "${path.module}/../builds/lambda.zip"
}

# -----------------------------------------------------------------------------
# CLOUDWATCH LOG GROUP
# We create this explicitly so Terraform manages its lifecycle.
# If you don't create it, Lambda auto-creates it but Terraform won't track it.
# retention_in_days: how long logs are kept before auto-deletion (cost control)
# -----------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "lambda_logs" {
  name              = "/aws/lambda/${var.function_name}"
  retention_in_days = 7  # keep logs for 7 days

  tags = {
    Project = var.function_name
  }
}

# -----------------------------------------------------------------------------
# THE LAMBDA FUNCTION RESOURCE
# This is the core resource. Let's go through every argument:
# -----------------------------------------------------------------------------
resource "aws_lambda_function" "main" {
  function_name = var.function_name

  # PACKAGING: point to the zip file created above
  filename         = data.archive_file.lambda_zip.output_path
  # source_code_hash: Terraform uses this to detect if code changed.
  # If hash is same, Terraform skips re-upload. If different, it redeploys.
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  # RUNTIME: which Python version to use
  runtime = var.runtime  # python3.12

  # HANDLER: tells Lambda which file and function to call
  # Format: <filename_without_extension>.<function_name>
  handler = var.handler  # handler.handler = handler.py -> handler()

  # IAM ROLE: the execution role we created in iam.tf
  role = aws_iam_role.lambda_exec.arn

  # MEMORY: RAM allocated (128MB to 10240MB)
  # CPU scales proportionally - more memory = faster CPU too
  memory_size = var.memory_size  # 128 MB

  # TIMEOUT: max seconds Lambda will run before killing the invocation
  timeout = var.timeout  # 30 seconds

  # ARCHITECTURE: x86_64 or arm64 (arm64 = Graviton, cheaper + faster for most workloads)
  architectures = ["x86_64"]

  # EPHEMERAL STORAGE: /tmp directory size in MB (512 to 10240)
  # Lambda functions can write temp files here during execution
  ephemeral_storage {
    size = 512  # 512 MB of /tmp space
  }

  # ENVIRONMENT VARIABLES: key-value pairs available inside your function
  # Access via os.environ.get("KEY") in Python
  environment {
    variables = {
      APP_ENV       = var.app_env        # "dev"
      FUNCTION_NAME = var.function_name
      DB_HOST       = "db.example.com"   # in real world, use SSM Parameter Store
      MAX_RETRIES   = "3"                # env vars are always strings, even numbers
      FEATURE_FLAG  = "true"             # parse in code as needed
    }
  }

  # Ensure log group exists before Lambda is created
  # Otherwise Lambda might try to log before the group exists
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
# LAMBDA ALIAS
# An alias is a named pointer to a specific version of your Lambda.
# Instead of calling the function directly, callers use the alias.
# This enables blue/green deployments - you can shift traffic between versions.
#
# "live" alias currently points to $LATEST (the most recent unpublished code)
# Later you can point it to a published version number like "1", "2", etc.
# -----------------------------------------------------------------------------
resource "aws_lambda_alias" "live" {
  name             = "live"
  description      = "Live alias pointing to latest deployment"
  function_name    = aws_lambda_function.main.function_name
  function_version = "$LATEST"
  # To point to a published version instead:
  # function_version = aws_lambda_function.main.version
}

# -----------------------------------------------------------------------------
# RESERVED CONCURRENCY (optional, commented out by default)
# This is what the "Throttle" button in the console does when set to 0.
# reserved_concurrent_executions = 0  means the function is DISABLED
# reserved_concurrent_executions = 5  means max 5 parallel executions
# reserved_concurrent_executions = -1 means use account-level concurrency pool
# -----------------------------------------------------------------------------
# -----------------------------------------------------------------------------
# FUNCTION URL
# Gives Lambda a dedicated HTTPS endpoint — no API Gateway needed.
# Two auth types:
#   AWS_IAM  = only signed AWS requests can call it (secure, internal use)
#   NONE     = public, anyone with the URL can call it (for public APIs/webhooks)
# -----------------------------------------------------------------------------
resource "aws_lambda_function_url" "main" {
  function_name      = aws_lambda_function.main.function_name
  authorization_type = "NONE"  # public URL for learning purposes

  # CORS config — needed if you call this URL from a browser/frontend
  cors {
    allow_credentials = false
    allow_origins     = ["*"]           # in prod, restrict to your domain
    allow_methods     = ["GET", "POST"]
    allow_headers     = ["Content-Type"]
    max_age           = 300             # browser caches CORS preflight for 300s
  }
}
#   function_name = aws_lambda_function.main.function_name
#   maximum_retry_attempts       = 2   # for async invocations, retry on failure
#   maximum_event_age_in_seconds = 300 # discard events older than 5 minutes
# }
