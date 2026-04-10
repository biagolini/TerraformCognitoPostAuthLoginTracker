# ============================================================================
# Cognito - User Pool with Post Authentication Trigger
# ============================================================================

resource "aws_cognito_user_pool" "main" {
  name              = "${var.project_prefix}-user-pool"
  mfa_configuration = "OFF"

  auto_verified_attributes = ["email"]
  username_attributes      = ["email"]

  username_configuration {
    case_sensitive = false
  }

  password_policy {
    minimum_length    = 8
    require_lowercase = true
    require_uppercase = true
    require_numbers   = true
    require_symbols   = false
  }

  lambda_config {
    post_authentication = aws_lambda_function.functions["post_auth"].arn
  }

  tags = { Name = "${var.project_prefix}-user-pool" }
}

resource "aws_cognito_user_pool_domain" "main" {
  domain       = "${var.project_prefix}-${random_id.bucket_suffix.hex}"
  user_pool_id = aws_cognito_user_pool.main.id
}

resource "aws_cognito_user_pool_client" "web" {
  name         = "web-client"
  user_pool_id = aws_cognito_user_pool.main.id

  generate_secret                      = false
  allowed_oauth_flows_user_pool_client = true
  allowed_oauth_flows                  = ["code"]
  allowed_oauth_scopes                 = ["email", "openid", "profile"]
  supported_identity_providers         = ["COGNITO"]
  explicit_auth_flows                  = ["ALLOW_USER_SRP_AUTH", "ALLOW_USER_PASSWORD_AUTH", "ALLOW_REFRESH_TOKEN_AUTH"]

  callback_urls = ["http://localhost:3000/callback.html"]
  logout_urls   = ["http://localhost:3000"]

  token_validity_units {
    access_token  = "minutes"
    id_token      = "minutes"
    refresh_token = "days"
  }

  access_token_validity  = 60
  id_token_validity      = 60
  refresh_token_validity = 1
}

# ============================================================================
# Cognito - Seed Users
# ============================================================================

resource "aws_cognito_user" "seed" {
  for_each     = toset(var.seed_users)
  user_pool_id = aws_cognito_user_pool.main.id
  username     = each.value

  attributes = {
    email          = each.value
    email_verified = true
  }

  lifecycle {
    ignore_changes = [attributes]
  }
}
