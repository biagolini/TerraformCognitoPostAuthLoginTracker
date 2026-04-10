# ============================================================================
# DynamoDB - Login Events
# ============================================================================

resource "aws_dynamodb_table" "login_events" {
  name         = "${var.project_prefix}-login-events"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "email"
  range_key    = "loginTimestamp"

  attribute {
    name = "email"
    type = "S"
  }

  attribute {
    name = "loginTimestamp"
    type = "S"
  }

  tags = { Name = "${var.project_prefix}-login-events" }
}
