# =============================================================================
# TERRAFORM CONFIGURATION
# =============================================================================

# terraform block: defines which version of Terraform and which providers
# (plugins) this project needs. Think of providers as SDKs for cloud platforms.
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"  # official AWS provider from HashiCorp registry
      version = "~> 5.0"         # use any 5.x version
    }
  }
}

# =============================================================================
# PROVIDER CONFIGURATION
# =============================================================================

# The AWS provider tells Terraform HOW to talk to AWS.
# It uses your local AWS CLI credentials (~/.aws/credentials) by default.
provider "aws" {
  region  = var.aws_region  # ap-south-1 (Mumbai) - defined in variables.tf
  profile = "devops-readonly"  # AWS SSO profile from ~/.aws/config
}

# =============================================================================
# DATA SOURCES
# =============================================================================

# Data sources let you READ existing AWS info without creating anything.
# Here we fetch the current AWS account ID and region dynamically.
# Useful so we don't hardcode account IDs in ARNs.
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
