import json


def handler(event, context):
    for record in event.get("Records", []):
        message = json.loads(record["body"])
        print(json.dumps({
            "message": "Notification event received",
            "order": message.get("detail", message),
        }))
    return {"statusCode": 200}
