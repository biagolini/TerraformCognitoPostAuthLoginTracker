# Cognito Post Authentication Login Tracker

> **Disclaimer:** This project was created solely to study and demonstrate an AWS architecture pattern. The goal is to explore how the Cognito Post Authentication Lambda trigger can be used to track login events in DynamoDB, not to develop a production-grade application. The entire codebase -- including infrastructure, Lambda functions, and the HTML frontend -- was built using vibe coding and has not been formally reviewed. The sole purpose was to create a reproducible environment so that readers of the accompanying blog post could quickly spin up a working example. This is far from a production-ready solution: it lacks proper error handling, security hardening, observability, and many other concerns that a real system would require. Do not use this code in production or in any context involving real sensitive data.

This POC demonstrates a two-phase login tracking strategy using AWS Cognito:

1. **Before authentication** -- the frontend records a login intent via API Gateway, capturing the user's IP address and browser information.
2. **After authentication** -- the Cognito Post Authentication trigger fires a Lambda that confirms the login intent in DynamoDB, enriching it with Cognito metadata.

This approach works around the limitation that the Cognito Post Authentication trigger event does not include the source IP address.

## Architecture Overview

![Architecture Diagram](doc/CognitoAuthInfo.jpg)

The solution works in two phases:

**Phase 1 -- Login Intent (pre-auth):**
1. Frontend sends email + userAgent to API Gateway (`POST /login-intent`)
2. API Gateway adds the sourceIp from the request context
3. `fn_login_intent` Lambda writes a PENDING record to DynamoDB

4. Frontend authenticates with Cognito via SRP Auth

**Phase 2 -- Login Confirmation (post-auth):**
5. Cognito fires the Post Auth Trigger after successful authentication
6. `fn_post_auth` Lambda updates the PENDING record to CONFIRMED with all Cognito metadata

## Project Structure

```
.
|-- Backend/                   # Terraform infrastructure
|   |-- README.md
|   `-- ...
|-- Frontend/                  # Static HTML frontend
|   |-- README.md
|   `-- ...
`-- README.md                  # This file
```

| Folder | Description |
|--------|-------------|
| `Backend/` | Terraform module that provisions Cognito, API Gateway, Lambda, DynamoDB, and S3. See [Backend/README.md](Backend/README.md) for deployment instructions. |
| `Frontend/` | Two static HTML pages (login + home) that authenticate directly via the Cognito SDK. See [Frontend/README.md](Frontend/README.md) for usage instructions. |

## AWS Resources

| Resource | Description |
|----------|-------------|
| Cognito User Pool | MFA OFF, with `post_authentication` Lambda trigger |
| Cognito App Client | SRP + USER_PASSWORD_AUTH flows, scopes: openid, email, profile |
| API Gateway (REST) | Public `POST /login-intent` endpoint (no auth, pre-login) |
| Lambda Functions (2) | Python 3.13 -- `fn_login_intent` and `fn_post_auth` |
| DynamoDB Table | `login-events` (email + loginTimestamp) |
| S3 Bucket | Static website hosting for the frontend |
| CloudWatch Logs | Lambda logs (7-day retention) |

## DynamoDB Schema

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `email` (PK) | S | Frontend | User email |
| `loginTimestamp` (SK) | S | fn_login_intent | ISO timestamp of login intent |
| `sourceIp` | S | API Gateway | IP from request context |
| `userAgent` | S | Frontend | Browser user agent |
| `status` | S | Both | `PENDING` then `CONFIRMED` |
| `cognitoSub` | S | fn_post_auth | Cognito user sub (UUID) |
| `userName` | S | fn_post_auth | Cognito userName |
| `userPoolId` | S | fn_post_auth | Cognito User Pool ID |
| `triggerSource` | S | fn_post_auth | e.g. `PostAuthentication_Authentication` |
| `cognitoRegion` | S | fn_post_auth | AWS region |
| `clientId` | S | fn_post_auth | App Client ID |
| `confirmedAt` | S | fn_post_auth | ISO timestamp of confirmation |

## Quick Start

### 1. Deploy infrastructure

```bash
cd Backend/environments/dev
cp backend.hcl.example backend.hcl    # Edit with your S3 state bucket
cp terraform.tfvars.example terraform.tfvars  # Edit with your values
terraform init -backend-config=backend.hcl
terraform plan -out=tfplan
terraform apply "tfplan"
```

### 2. Run frontend locally

```bash
cd Frontend
python3 -m http.server 3000
```

Open `http://localhost:3000` in your browser.

### 3. Test the flow

1. Enter email and password on the login page
2. On first login, set a new password when prompted
3. After successful login, check the DynamoDB table -- you should see a record with `status=CONFIRMED`, the source IP, and all Cognito metadata

## Key Technical Details

- The Cognito Post Authentication trigger event does not include the source IP. This POC works around that by recording the IP in a separate pre-auth step via API Gateway.
- The `POST /login-intent` endpoint is public (no authentication) since the user has not logged in yet.
- The frontend uses `amazon-cognito-identity-js` via CDN to authenticate directly with Cognito (SRP flow), avoiding the Hosted UI redirect.
- Cognito rejects HTTP callback URLs except for `localhost`. Since we use SDK-based auth instead of OAuth redirect, this is not an issue.
- Seed users are created with a temporary password. On first login, Cognito prompts for a new password (handled by the frontend).

## Cleanup

```bash
cd Backend/environments/dev
terraform destroy
```

## Contributing

Contributions are welcome! Feel free to open issues or submit pull requests.

## License

This project is open source and available under the MIT License.
