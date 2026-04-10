# HTML Frontend - Post Authentication Login Tracker

> **Disclaimer:** This frontend was built solely to test an AWS infrastructure architecture. It serves only as a test interface for the Cognito Post Authentication trigger POC. Do not use this code for production purposes.

Static HTML frontend for the Post Authentication Login Tracker POC. Authenticates directly with AWS Cognito using the `amazon-cognito-identity-js` SDK (loaded via CDN), without relying on the Cognito Hosted UI.

## Features

- Custom login form (email + password) -- no redirect to Cognito Hosted UI
- Login intent recording (IP + user agent) before authentication
- New password challenge handling (first login with temporary password)
- JWT token decoding to display user information after login
- No build step, no dependencies, no framework -- plain HTML + JavaScript

## Project Structure

```
Frontend/
|-- index.html     # Login page (email + password form, Cognito SDK auth)
|-- home.html      # Post-login page (displays user info from JWT, logout button)
`-- README.md
```

### index.html

The login page. Contains two forms:

1. **Login form** -- email and password fields. On submit:
   - Calls `POST /login-intent` to record the login attempt with IP and user agent
   - Authenticates with Cognito via the SDK (SRP flow)
   - On success, stores the `id_token` in `sessionStorage` and redirects to `home.html`

2. **New password form** -- shown automatically on first login when Cognito requires a password change (seed users are created with temporary passwords). After setting the new password, authentication completes normally.

### home.html

The post-login page. Reads the `id_token` from `sessionStorage`, decodes the JWT payload, and displays the user's email, Cognito sub, and token validity timestamps. Includes a logout button that clears the session and redirects back to the login page.

If no token is found in `sessionStorage`, the page redirects to `index.html`.

## Configuration

The Cognito and API Gateway configuration is hardcoded in the `CONFIG` object at the top of each HTML file. After deploying the backend, update these values with the Terraform outputs:

```bash
cd ../Backend/environments/dev
terraform output frontend_config
```

The values to update in `index.html`:

```javascript
const CONFIG = {
    API_URL: 'https://xxxxxxxxxx.execute-api.xx-xxxx-x.amazonaws.com/dev',
    USER_POOL_ID: 'xx-xxxx-x_xxxxxxxxx',
    CLIENT_ID: 'xxxxxxxxxxxxxxxxxxxxxxxxxx',
};
```

## Prerequisites

- A deployed backend (see [Backend/README.md](../Backend/README.md))
- Python 3 (for the local HTTP server) or any static file server

## Running Locally

```bash
python3 -m http.server 3000
```

Open `http://localhost:3000` in your browser.

## Authentication Details

- **SDK**: `amazon-cognito-identity-js` v6 loaded via jsDelivr CDN
- **Auth flow**: USER_SRP_AUTH (Secure Remote Password)
- **Token storage**: `id_token` in `sessionStorage` (cleared on tab close)
- **No OAuth redirect flow**: authentication happens entirely in the browser via the Cognito API

## Contributing

Contributions are welcome! Feel free to open issues or submit pull requests.
