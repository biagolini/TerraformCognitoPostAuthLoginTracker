# ============================================================================
# Locals
# ============================================================================

locals {
  frontend_url = "http://${aws_s3_bucket_website_configuration.frontend.website_endpoint}"
}
