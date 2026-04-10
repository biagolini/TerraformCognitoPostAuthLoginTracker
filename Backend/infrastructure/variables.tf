# ============================================================================
# Variables
# ============================================================================

variable "project_prefix" {
  description = "Project identifier prefix"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "seed_users" {
  description = "List of emails to pre-register in Cognito"
  type        = list(string)
  default     = []
}
