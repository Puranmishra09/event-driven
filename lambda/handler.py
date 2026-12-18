import base64
import json
import logging
import os

import boto3
from botocore.exceptions import BotoCoreError, ClientError

logger = logging.getLogger()
logger.setLevel(logging.INFO)

REGION = os.environ.get("AWS_REGION_NAME", os.environ.get("AWS_REGION", "us-east-1"))
MODEL_ID = os.environ.get("BEDROCK_MODEL_ID", "amazon.nova-lite-v1:0")
MAX_PROMPT_CHARS = int(os.environ.get("MAX_PROMPT_CHARS", "4000"))
MAX_TOKENS = int(os.environ.get("MAX_TOKENS", "300"))

bedrock = boto3.client("bedrock-runtime", region_name=REGION)


def response(status_code, payload):
    return {
        "statusCode": status_code,
        "headers": {
            "content-type": "application/json",
            "cache-control": "no-store",
        },
        "body": json.dumps(payload),
    }


def lambda_handler(event, context):
    try:
        raw_body = event.get("body") or "{}"
        if event.get("isBase64Encoded"):
            raw_body = base64.b64decode(raw_body).decode("utf-8")

        body = json.loads(raw_body)
        prompt = body.get("prompt") if isinstance(body, dict) else None

        if not isinstance(prompt, str) or not prompt.strip():
            return response(400, {"error": "Request JSON must include a non-empty 'prompt' string."})

        prompt = prompt.strip()
        if len(prompt) > MAX_PROMPT_CHARS:
            return response(413, {"error": f"Prompt must be at most {MAX_PROMPT_CHARS} characters."})

        result = bedrock.converse(
            modelId=MODEL_ID,
            messages=[
                {
                    "role": "user",
                    "content": [{"text": prompt}],
                }
            ],
            inferenceConfig={
                "maxTokens": MAX_TOKENS,
                "temperature": 0.2,
            },
        )

        answer = result["output"]["message"]["content"][0]["text"]
        usage = result.get("usage", {})

        # Do not log prompts or model responses; only metadata.
        logger.info(
            "Bedrock invocation completed; request_id=%s input_tokens=%s output_tokens=%s",
            getattr(context, "aws_request_id", "unknown"),
            usage.get("inputTokens"),
            usage.get("outputTokens"),
        )

        return response(
            200,
            {
                "answer": answer,
                "model_id": MODEL_ID,
                "usage": usage,
            },
        )

    except json.JSONDecodeError:
        return response(400, {"error": "Request body must be valid JSON."})
    except (ClientError, BotoCoreError):
        logger.exception("Bedrock invocation failed.")
        return response(502, {"error": "The model request failed. Check Lambda logs and Bedrock model access."})
    except Exception:
        logger.exception("Unexpected application error.")
        return response(500, {"error": "Internal server error."})
