import argparse
import json
import os
import sys

import boto3
import requests
from requests_aws4auth import AWS4Auth


def main():
    parser = argparse.ArgumentParser(description="Invoke the IAM-protected Bedrock chat API.")
    parser.add_argument("--url", default=os.getenv("BEDROCK_API_URL"), help="API URL from terraform output api_url")
    parser.add_argument("--prompt", required=True, help="Prompt to send to Bedrock")
    args = parser.parse_args()

    if not args.url:
        parser.error("Provide --url or set BEDROCK_API_URL.")

    region = os.getenv("AWS_REGION", "us-east-1")
    session = boto3.Session(region_name=region)
    credentials = session.get_credentials()
    if credentials is None:
        sys.exit("No AWS credentials found. Configure an AWS profile or environment credentials.")

    frozen = credentials.get_frozen_credentials()
    auth = AWS4Auth(
        frozen.access_key,
        frozen.secret_key,
        region,
        "execute-api",
        session_token=frozen.token,
    )

    response = requests.post(
        args.url,
        auth=auth,
        json={"prompt": args.prompt},
        timeout=35,
    )

    print(f"HTTP {response.status_code}")
    try:
        print(json.dumps(response.json(), indent=2))
    except ValueError:
        print(response.text)

    response.raise_for_status()


if __name__ == "__main__":
    main()
