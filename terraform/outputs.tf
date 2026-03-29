# =============================================================================
# OUTPUTS
# Outputs print useful values after `terraform apply` completes.
# They're also used to pass values between Terraform modules.
# =============================================================================

output "lambda_function_name" {
  description = "Name of the Lambda function"
  value       = aws_lambda_function.main.function_name
}

output "lambda_function_arn" {
  description = "Full ARN of the Lambda function (used to reference it from other services)"
  value       = aws_lambda_function.main.arn
}

output "lambda_alias_arn" {
  description = "ARN of the live alias"
  value       = aws_lambda_alias.live.arn
}

output "lambda_invoke_arn" {
  description = "ARN used by API Gateway to invoke this Lambda (via alias)"
  value       = aws_lambda_alias.live.invoke_arn
}

output "lambda_role_arn" {
  description = "IAM execution role ARN"
  value       = aws_iam_role.lambda_exec.arn
}

output "cloudwatch_log_group" {
  description = "CloudWatch log group where Lambda logs are stored"
  value       = aws_cloudwatch_log_group.lambda_logs.name
}

output "lambda_function_url" {
  description = "Public HTTPS URL to invoke Lambda directly"
  value       = aws_lambda_function_url.main.function_url
}

output "aws_account_id" {
  description = "AWS Account ID being used"
  value       = data.aws_caller_identity.current.account_id
}
