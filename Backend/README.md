# Terraform - Post Authentication Login Tracker

> **Disclaimer:** This project is a Proof of Concept built using vibe coding. It has not been formally reviewed and is not intended for production use.

Terraform infrastructure for a POC that tracks user logins using the AWS Cognito Post Authentication trigger. Each login is recorded in DynamoDB with the user's IP address, browser information, and Cognito authentication metadata.

## Architecture

![Architecture Diagram](../doc/CognitoAuthInfo.jpg)

**Phase 1 (pre-auth):** Frontend sends email + userAgent to API Gateway, which adds the sourceIp. Lambda writes a PENDING record to DynamoDB.

**Phase 2 (post-auth):** After successful SRP authentication, Cognito fires the Post Auth Trigger. Lambda updates the record to CONFIRMED with all Cognito metadata.

## AWS Resources Provisioned

| Resource | Description |
|----------|-------------|
| Cognito User Pool | MFA OFF, with `post_authentication` Lambda trigger |
| Cognito App Client | SRP + USER_PASSWORD_AUTH flows, scopes: openid, email, profile |
| API Gateway (REST) | Public `POST /login-intent` endpoint (no auth, CORS enabled) |
| Lambda Functions (2) | Python 3.13 -- `fn_login_intent` and `fn_post_auth` |
| DynamoDB Table | `login-events` (email + loginTimestamp) |
| S3 Bucket | Static website hosting for the HTML frontend |
| CloudWatch Logs | Lambda logs (7-day retention) |
| IAM Role | Lambda execution role (DynamoDB PutItem/UpdateItem/Query) |

## Project Structure

```
Backend/
|-- infrastructure/                    # Reusable Terraform module
|   |-- aws_cognito.tf                 # User Pool + Post Auth trigger + App Client + Seed Users
|   |-- aws_api_gateway.tf             # REST API -- POST /login-intent (public, CORS)
|   |-- aws_lambda.tf                  # 2 Lambda functions + IAM role + permissions
|   |-- aws_dynamodb.tf                # login-events table
|   |-- aws_s3.tf                      # S3 bucket for frontend hosting
|   |-- variables.tf                   # Module input variables
|   |-- outputs.tf                     # Module outputs (incl. frontend config snippet)
|   |-- locals.tf                      # Derived values
|   `-- lambda_src/
|       |-- fn_login_intent/
|       |   `-- index.py               # Records PENDING login intent with IP + userAgent
|       `-- fn_post_auth/
|           `-- index.py               # Cognito trigger -- updates PENDING to CONFIRMED
|-- environments/
|   `-- dev/
|       |-- config.tf                  # Provider and backend configuration
|       |-- main.tf                    # Module call with environment-specific variables
|       |-- backend.hcl.example        # Backend configuration template
|       `-- terraform.tfvars.example   # Variables template
|-- .gitignore
`-- README.md
```

## Lambda Functions

### fn_login_intent

Called by the frontend before authentication. Receives the user's email and browser user agent via the request body. The source IP is extracted from the API Gateway request context. Writes a record to DynamoDB with `status=PENDING`.

### fn_post_auth

Invoked by the Cognito Post Authentication trigger after a successful login. Queries DynamoDB for the most recent PENDING record matching the user's email and updates it to `status=CONFIRMED`, adding all available Cognito event data: `sub`, `userName`, `userPoolId`, `triggerSource`, `region`, `clientId`, and a `confirmedAt` timestamp.

## Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.0
- AWS CLI configured with a profile
- An S3 bucket for Terraform remote state

## Deployment

### 1. Backend Configuration

```bash
cd environments/dev
cp backend.hcl.example backend.hcl
```

Edit `backend.hcl` with your S3 state bucket details:

```hcl
bucket  = "your-terraform-state-bucket"
key     = "post-auth-login-tracker-poc/dev/terraform.tfstate"
region  = "ca-central-1"
profile = "your-aws-profile"
```

The `backend.hcl` file is ignored by git for security.

### 2. Environment Variables

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:

```hcl
aws_region  = "ca-central-1"
aws_profile = "your-aws-profile"
seed_users  = ["user1@example.com", "user2@example.com"]
```

The `terraform.tfvars` file is ignored by git for security.

### 3. Deploy

```bash
terraform init -backend-config=backend.hcl
terraform plan -out=tfplan
terraform apply "tfplan"
```

After apply, run `terraform output frontend_config` to get the values needed for the frontend.

## Cleanup

```bash
cd environments/dev
terraform destroy
```

## Contributing

Contributions are welcome! Feel free to open issues or submit pull requests.

## License

This project is open source and available under the MIT License.
