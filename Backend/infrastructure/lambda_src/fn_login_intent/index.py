import json
import os
from datetime import datetime, timezone

import boto3

dynamodb = boto3.resource("dynamodb")
table = dynamodb.Table(os.environ["LOGIN_EVENTS_TABLE"])

HEADERS = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type",
}


def lambda_handler(event, context):
    try:
        body = json.loads(event.get("body", "{}"))
        email = body.get("email", "unknown")
        source_ip = event.get("requestContext", {}).get("identity", {}).get("sourceIp", "unknown")
        user_agent = body.get("userAgent", "unknown")
        timestamp = datetime.now(timezone.utc).isoformat()

        table.put_item(
            Item={
                "email": email.lower().strip(),
                "loginTimestamp": timestamp,
                "sourceIp": source_ip,
                "userAgent": user_agent,
                "status": "PENDING",
            }
        )

        return {
            "statusCode": 200,
            "headers": HEADERS,
            "body": json.dumps({"message": "Login intent recorded", "timestamp": timestamp}),
        }
    except Exception as e:
        print(f"Error: {e}")
        return {
            "statusCode": 500,
            "headers": HEADERS,
            "body": json.dumps({"message": "Internal error"}),
        }
