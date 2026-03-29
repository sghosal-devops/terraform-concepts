# =============================================================================
# IAM - Identity and Access Management
# =============================================================================
# Every Lambda function needs an IAM Execution Role.
# This role defines WHAT AWS services your Lambda is allowed to call.
# Without this, Lambda can't even write logs to CloudWatch.
#
# Think of it like: the role is your Lambda's "identity card" in AWS.
# =============================================================================

# -----------------------------------------------------------------------------
# TRUST POLICY (Assume Role Policy)
# This JSON document answers: WHO can use this role?
# Here we say: Lambda service (lambda.amazonaws.com) can assume this role.
# Without this, even if the role exists, Lambda can't use it.
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]  # AssumeRole = "pick up this identity"

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]  # only Lambda can assume this role
    }
  }
}

# -----------------------------------------------------------------------------
# IAM ROLE
# The actual role resource. Lambda will run AS this role.
# -----------------------------------------------------------------------------
resource "aws_iam_role" "lambda_exec" {
  name               = "${var.function_name}-exec-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json

  tags = {
    Project = var.function_name
  }
}

# -----------------------------------------------------------------------------
# CLOUDWATCH LOGS POLICY
# This policy document answers: WHAT can this role do?
# We allow Lambda to create log groups, log streams, and put log events.
# This is what makes console.log / print() / logger.info() show up in CloudWatch.
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "lambda_cloudwatch" {
  statement {
    effect = "Allow"
    actions = [
      "logs:CreateLogGroup",   # create the /aws/lambda/<function-name> log group
      "logs:CreateLogStream",  # create a stream per invocation
      "logs:PutLogEvents"      # actually write the log lines
    ]
    resources = [
      "arn:aws:logs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:log-group:/aws/lambda/${var.function_name}:*"
    ]
  }
}

# -----------------------------------------------------------------------------
# IAM POLICY (from the document above)
# -----------------------------------------------------------------------------
resource "aws_iam_policy" "lambda_cloudwatch" {
  name   = "${var.function_name}-cloudwatch-policy"
  policy = data.aws_iam_policy_document.lambda_cloudwatch.json
}

# -----------------------------------------------------------------------------
# ATTACH POLICY TO ROLE
# Policies and roles are separate in AWS. You must attach them explicitly.
# One role can have multiple policies attached.
# -----------------------------------------------------------------------------
resource "aws_iam_role_policy_attachment" "lambda_cloudwatch" {
  role       = aws_iam_role.lambda_exec.name
  policy_arn = aws_iam_policy.lambda_cloudwatch.arn
}
