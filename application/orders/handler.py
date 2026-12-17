import json
import os
import uuid
from datetime import datetime, timezone

import boto3

dynamodb = boto3.resource("dynamodb")
events = boto3.client("events")
table = dynamodb.Table(os.environ["ORDERS_TABLE"])
event_bus = os.environ["EVENT_BUS_NAME"]


def handler(event, context):
    try:
        body = event.get("body") or "{}"
        if event.get("isBase64Encoded"):
            import base64
            body = base64.b64decode(body).decode("utf-8")
        request = json.loads(body)

        customer_id = request.get("customer_id")
        items = request.get("items")
        if not customer_id or not isinstance(items, list) or not items:
            return response(400, {"message": "customer_id and a non-empty items list are required"})

        order_id = str(uuid.uuid4())
        created_at = datetime.now(timezone.utc).isoformat()
        order = {
            "order_id": order_id,
            "customer_id": str(customer_id),
            "items": items,
            "status": "RECEIVED",
            "created_at": created_at,
        }

        table.put_item(
            Item=order,
            ConditionExpression="attribute_not_exists(order_id)",
        )

        events.put_events(Entries=[{
            "Source": "sample.orders",
            "DetailType": "OrderCreated",
            "EventBusName": event_bus,
            "Detail": json.dumps(order),
        }])

        return response(201, {"order_id": order_id, "status": "RECEIVED"})
    except (ValueError, TypeError) as exc:
        return response(400, {"message": str(exc)})
    except Exception:
        # Do not return internal exception details to API callers.
        print("Order processing failed")
        raise


def response(status_code, body):
    return {
        "statusCode": status_code,
        "headers": {"content-type": "application/json"},
        "body": json.dumps(body),
    }
