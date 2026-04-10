import json
import os

import boto3
from boto3.dynamodb.conditions import Key

dynamodb = boto3.resource("dynamodb")
table = dynamodb.Table(os.environ["LOGIN_EVENTS_TABLE"])


def lambda_handler(event, context):
    print("Post Authentication Event:", json.dumps(event))

    email = event["request"]["userAttributes"].get("email", event["userName"]).lower().strip()

    # Find the most recent PENDING login intent for this email
    response = table.query(
        KeyConditionExpression=Key("email").eq(email),
        ScanIndexForward=False,
        Limit=5,
    )

    updated = False
    for item in response.get("Items", []):
        if item.get("status") == "PENDING":
            table.update_item(
                Key={"email": item["email"], "loginTimestamp": item["loginTimestamp"]},
                UpdateExpression="SET #s = :s, cognitoSub = :sub, userName = :un, userPoolId = :up, triggerSource = :ts, cognitoRegion = :rg, clientId = :ci, confirmedAt = :ca",
                ExpressionAttributeNames={"#s": "status"},
                ExpressionAttributeValues={
                    ":s": "CONFIRMED",
                    ":sub": event["request"]["userAttributes"].get("sub", ""),
                    ":un": event.get("userName", ""),
                    ":up": event.get("userPoolId", ""),
                    ":ts": event.get("triggerSource", ""),
                    ":rg": event.get("region", ""),
                    ":ci": event.get("callerContext", {}).get("clientId", ""),
                    ":ca": __import__("datetime").datetime.now(__import__("datetime").timezone.utc).isoformat(),
                },
            )
            updated = True
            break

    if not updated:
        print(f"No PENDING intent found for {email}")

    return event
