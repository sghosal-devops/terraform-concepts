# =============================================================================
# VARIABLES
# Variables make your Terraform reusable and configurable.
# You can override defaults via terraform.tfvars or -var flags.
# =============================================================================

variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "ap-south-1"  # Mumbai
}

variable "function_name" {
  description = "Name of the Lambda function"
  type        = string
  default     = "my-learning-lambda"
}

variable "runtime" {
  description = "Lambda runtime"
  type        = string
  default     = "python3.12"
}

variable "handler" {
  description = "Lambda handler in format filename.function_name"
  type        = string
  default     = "handler.handler"
  # This means: look in handler.py, call the function named handler()
}

variable "memory_size" {
  description = "Memory allocated to Lambda in MB (128 to 10240)"
  type        = number
  default     = 128
  # More memory = more CPU too. Lambda CPU scales proportionally with memory.
}

variable "timeout" {
  description = "Max execution time in seconds (1 to 900)"
  type        = number
  default     = 30
  # If your function runs longer than this, Lambda kills it with a timeout error.
}

variable "app_env" {
  description = "Application environment (dev, staging, prod)"
  type        = string
  default     = "dev"
}
