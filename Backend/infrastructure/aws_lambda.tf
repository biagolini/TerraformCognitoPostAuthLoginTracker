# ============================================================================
# Lambda Functions
# ============================================================================

locals {
  lambdas_config = {
    login_intent = {
      name_key    = "fn-login-intent"
      description = "Records login intent with IP and user agent"
      handler     = "index.lambda_handler"
      code_path   = "lambda_src/fn_login_intent"
      environment_variables = {
        LOGIN_EVENTS_TABLE = aws_dynamodb_table.login_events.name
      }
    }
    post_auth = {
      name_key    = "fn-post-auth"
      description = "Cognito Post Authentication trigger - confirms login in DynamoDB"
      handler     = "index.lambda_handler"
      code_path   = "lambda_src/fn_post_auth"
      environment_variables = {
        LOGIN_EVENTS_TABLE = aws_dynamodb_table.login_events.name
      }
    }
  }
}

# ============================================================================
# ZIP packages
# ============================================================================

data "archive_file" "lambda_zip" {
  for_each    = local.lambdas_config
  type        = "zip"
  source_dir  = "${path.module}/${each.value.code_path}"
  output_path = "${path.module}/.terraform/lambda_packages/${each.key}.zip"
}

# ============================================================================
# IAM Role (shared)
# ============================================================================

resource "aws_iam_role" "lambda" {
  name = "${var.project_prefix}-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy" "lambda_dynamodb" {
  name = "dynamodb-access"
  role = aws_iam_role.lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "dynamodb:PutItem",
        "dynamodb:UpdateItem",
        "dynamodb:Query"
      ]
      Resource = [aws_dynamodb_table.login_events.arn]
    }]
  })
}

# ============================================================================
# Lambda Functions
# ============================================================================

resource "aws_lambda_function" "functions" {
  for_each = local.lambdas_config

  function_name    = "${var.project_prefix}-${each.value.name_key}"
  description      = each.value.description
  role             = aws_iam_role.lambda.arn
  handler          = each.value.handler
  runtime          = "python3.13"
  memory_size      = 128
  timeout          = 10
  filename         = data.archive_file.lambda_zip[each.key].output_path
  source_code_hash = data.archive_file.lambda_zip[each.key].output_base64sha256

  environment {
    variables = each.value.environment_variables
  }

  tags = { Name = "${var.project_prefix}-${each.value.name_key}" }
}

# ============================================================================
# CloudWatch Log Groups
# ============================================================================

resource "aws_cloudwatch_log_group" "lambda_logs" {
  for_each          = local.lambdas_config
  name              = "/aws/lambda/${var.project_prefix}-${each.value.name_key}"
  retention_in_days = 7
}

# ============================================================================
# Permissions
# ============================================================================

# Cognito permission to invoke post_auth Lambda
resource "aws_lambda_permission" "cognito_post_auth" {
  statement_id  = "AllowCognitoInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.functions["post_auth"].function_name
  principal     = "cognito-idp.amazonaws.com"
  source_arn    = aws_cognito_user_pool.main.arn
}

# API Gateway permission to invoke login_intent Lambda
resource "aws_lambda_permission" "api_gateway_login_intent" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.functions["login_intent"].function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.main.execution_arn}/*/*"
}
