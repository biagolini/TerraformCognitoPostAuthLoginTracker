# ============================================================================
# Outputs
# ============================================================================

output "frontend_bucket_name" {
  description = "S3 bucket name for frontend"
  value       = aws_s3_bucket.frontend.id
}

output "frontend_website_url" {
  description = "S3 static website URL"
  value       = local.frontend_url
}

output "cognito_user_pool_id" {
  value = aws_cognito_user_pool.main.id
}

output "cognito_client_id" {
  value = aws_cognito_user_pool_client.web.id
}

output "cognito_domain" {
  value = "https://${aws_cognito_user_pool_domain.main.domain}.auth.${var.aws_region}.amazoncognito.com"
}

output "api_gateway_url" {
  value = aws_api_gateway_stage.main.invoke_url
}

output "frontend_config" {
  description = "Configuration for frontend HTML files"
  value       = <<-EOT

  ============================================================
  Frontend Configuration
  ============================================================

  API_URL:        ${aws_api_gateway_stage.main.invoke_url}
  COGNITO_DOMAIN: https://${aws_cognito_user_pool_domain.main.domain}.auth.${var.aws_region}.amazoncognito.com
  CLIENT_ID:      ${aws_cognito_user_pool_client.web.id}
  REDIRECT_URI:   http://localhost:3000/callback.html
  LOGOUT_URI:     http://localhost:3000
  S3_BUCKET:      ${aws_s3_bucket.frontend.id}

  Deploy command:
  aws s3 sync ../../Frontend/ s3://${aws_s3_bucket.frontend.id} --profile <your-aws-profile>

  EOT
}
