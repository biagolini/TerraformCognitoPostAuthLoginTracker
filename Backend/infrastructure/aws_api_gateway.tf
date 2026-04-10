# ============================================================================
# API Gateway - Login Intent (public endpoint, pre-authentication)
# ============================================================================

resource "aws_api_gateway_rest_api" "main" {
  name        = "${var.project_prefix}-api"
  description = "Post Auth POC - Login Intent API"

  endpoint_configuration {
    types = ["REGIONAL"]
  }
}

# /login-intent
resource "aws_api_gateway_resource" "login_intent" {
  rest_api_id = aws_api_gateway_rest_api.main.id
  parent_id   = aws_api_gateway_rest_api.main.root_resource_id
  path_part   = "login-intent"
}

# POST /login-intent (no auth - user hasn't logged in yet)
resource "aws_api_gateway_method" "login_intent" {
  rest_api_id   = aws_api_gateway_rest_api.main.id
  resource_id   = aws_api_gateway_resource.login_intent.id
  http_method   = "POST"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "login_intent" {
  rest_api_id             = aws_api_gateway_rest_api.main.id
  resource_id             = aws_api_gateway_resource.login_intent.id
  http_method             = aws_api_gateway_method.login_intent.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.functions["login_intent"].invoke_arn
}

# OPTIONS /login-intent (CORS)
resource "aws_api_gateway_method" "login_intent_cors" {
  rest_api_id   = aws_api_gateway_rest_api.main.id
  resource_id   = aws_api_gateway_resource.login_intent.id
  http_method   = "OPTIONS"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "login_intent_cors" {
  rest_api_id = aws_api_gateway_rest_api.main.id
  resource_id = aws_api_gateway_resource.login_intent.id
  http_method = aws_api_gateway_method.login_intent_cors.http_method
  type        = "MOCK"

  request_templates = {
    "application/json" = "{\"statusCode\": 200}"
  }
}

resource "aws_api_gateway_method_response" "login_intent_cors" {
  rest_api_id = aws_api_gateway_rest_api.main.id
  resource_id = aws_api_gateway_resource.login_intent.id
  http_method = aws_api_gateway_method.login_intent_cors.http_method
  status_code = "200"

  response_parameters = {
    "method.response.header.Access-Control-Allow-Headers" = true
    "method.response.header.Access-Control-Allow-Methods" = true
    "method.response.header.Access-Control-Allow-Origin"  = true
  }
}

resource "aws_api_gateway_integration_response" "login_intent_cors" {
  rest_api_id = aws_api_gateway_rest_api.main.id
  resource_id = aws_api_gateway_resource.login_intent.id
  http_method = aws_api_gateway_method.login_intent_cors.http_method
  status_code = aws_api_gateway_method_response.login_intent_cors.status_code

  response_parameters = {
    "method.response.header.Access-Control-Allow-Headers" = "'Content-Type'"
    "method.response.header.Access-Control-Allow-Methods" = "'POST,OPTIONS'"
    "method.response.header.Access-Control-Allow-Origin"  = "'*'"
  }
}

# ============================================================================
# Deployment + Stage
# ============================================================================

resource "aws_api_gateway_deployment" "main" {
  rest_api_id = aws_api_gateway_rest_api.main.id

  triggers = {
    redeployment = sha256(jsonencode([
      aws_api_gateway_method.login_intent,
      aws_api_gateway_integration.login_intent,
      aws_api_gateway_method.login_intent_cors,
      aws_api_gateway_integration.login_intent_cors,
    ]))
  }

  depends_on = [
    aws_api_gateway_integration.login_intent,
    aws_api_gateway_integration.login_intent_cors,
  ]

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_api_gateway_stage" "main" {
  stage_name    = "dev"
  rest_api_id   = aws_api_gateway_rest_api.main.id
  deployment_id = aws_api_gateway_deployment.main.id

  tags = { Name = "${var.project_prefix}-api-dev" }
}
