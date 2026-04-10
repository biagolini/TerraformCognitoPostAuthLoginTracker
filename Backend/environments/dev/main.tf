# ============================================================================
# Environment: dev
# ============================================================================

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "aws_profile" {
  description = "AWS CLI profile name"
  type        = string
}

variable "seed_users" {
  description = "List of emails to pre-register in Cognito"
  type        = list(string)
  default     = []
}

locals {
  tags = {
    env       = "dev"
    managedby = "terraform"
    project   = "post-auth-login-tracker-poc"
  }
}

module "main" {
  source = "../../infrastructure"

  project_prefix = "post-auth-login-tracker-poc"
  aws_region     = var.aws_region
  seed_users     = var.seed_users
}

# ============================================================================
# Outputs
# ============================================================================

output "frontend_bucket_name" {
  value = module.main.frontend_bucket_name
}

output "frontend_website_url" {
  value = module.main.frontend_website_url
}

output "cognito_user_pool_id" {
  value = module.main.cognito_user_pool_id
}

output "cognito_client_id" {
  value = module.main.cognito_client_id
}

output "cognito_domain" {
  value = module.main.cognito_domain
}

output "api_gateway_url" {
  value = module.main.api_gateway_url
}

output "frontend_config" {
  value = module.main.frontend_config
}
