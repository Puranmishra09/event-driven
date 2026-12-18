import os
import sys
import boto3
from botocore.exceptions import ClientError

REGION = os.getenv("AWS_REGION", "us-east-1")
MODEL_ID = os.getenv("BEDROCK_MODEL_ID", "amazon.nova-lite-v1:0")

def ask_bedrock(prompt: str) -> str:
    # Uses the temporary credentials supplied to the GitHub Actions runner
    # (or the normal AWS credential chain when run locally).
    client = boto3.client("bedrock-runtime", region_name=REGION)

    response = client.converse(
        modelId=MODEL_ID,
        messages=[
            {
                "role": "user",
                "content": [{"text": prompt}],
            }
        ],
        inferenceConfig={
            "maxTokens": 200,
            "temperature": 0.2,
        },
    )

    answer = response["output"]["message"]["content"][0]["text"]
    usage = response.get("usage", {})
    print(answer)
    print(f"\nToken usage: {usage}")
    return answer

if __name__ == "__main__":
    prompt = " ".join(sys.argv[1:]).strip()
    if not prompt:
        prompt = input("Ask Bedrock: ").strip()

    if not prompt:
        raise SystemExit("Please provide a prompt.")

    try:
        ask_bedrock(prompt)
    except ClientError as exc:
        print(f"AWS error: {exc}", file=sys.stderr)
        raise SystemExit(1)
