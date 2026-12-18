# Amazon Bedrock serverless chat API

Terraform + GitHub Actions OIDC + API Gateway HTTP API + Lambda + Amazon Bedrock.

## What this deploys

- API Gateway HTTP API with `POST /chat`.
- IAM (`AWS_IAM`) authorization on the API route: callers must sign requests
  with AWS Signature Version 4.
- Python 3.13 Lambda function.
- Lambda execution role with only CloudWatch logging and
  `bedrock:InvokeModel` for the configured foundation model.
- CloudWatch log group with 7-day retention.
- API Gateway throttling and Lambda reserved concurrency as traffic guardrails.
- No EC2, VPC, NAT Gateway, OpenSearch, database, custom domain, or provisioned
  Bedrock throughput.

The foundation model itself is an AWS-managed service; Terraform grants the
Lambda permission to invoke it. It does not provision model hardware.

## Free account plan and credits

AWS's current supported-services list includes API Gateway, Bedrock,
CloudWatch/CloudWatch Logs, IAM, Lambda, and S3 on the Free account plan.
Multi-Region and cross-Region features are not supported on that plan. This
project uses one region (`us-east-1`) and a direct in-region foundation model
ID, not a cross-Region inference profile.

Free account plan access does not mean every request is free. Bedrock model
inference is usage-priced. Review model pricing, account credit eligibility,
and the Billing console before testing. Credits are not a hard spending cap.
API throttling and Lambda reserved concurrency reduce accidental traffic but
do not guarantee a maximum bill.

Official references:
- Free-plan supported services:
  https://docs.aws.amazon.com/accounts/latest/reference/supported-services-sign-up-new.html
- Free Tier FAQ and account-plan rules:
  https://aws.amazon.com/free/free-tier-faqs/
- Bedrock pricing:
  https://aws.amazon.com/bedrock/pricing/
- API Gateway IAM authorization:
  https://docs.aws.amazon.com/apigateway/latest/developerguide/http-api-access-control-iam.html

## Prerequisites

- Existing GitHub Actions OIDC connection to AWS.
- Existing GitHub OIDC IAM role ARN.
- Terraform CLI 1.10 or newer.
- AWS CLI locally for the one-time backend bootstrap.
- Permission for the GitHub OIDC role to manage the resources described in
  `ci/README.md`.
- Bedrock model available in `us-east-1`; accept any model terms/access prompts
  in the Bedrock console before invocation.

## 1. Create the Terraform state bucket (one time)

The S3 backend bucket must exist before the main Terraform project can init.
Use an AWS identity with permission to create S3 buckets. Pick a globally
unique name and run from the repository root:

```powershell
cd bootstrap
terraform init
terraform apply -var="state_bucket_name=YOUR-GLOBALLY-UNIQUE-BUCKET-NAME"
```

Record the output bucket name. This bucket is deliberately separate from the
main stack, so destroying the app will not destroy its state storage.

The state bucket uses public-access blocking, versioning, and SSE-S3 encryption.
S3 storage and requests can incur small charges. Do not delete the bucket until
the main stack has been destroyed and you no longer need its state/history.

## 2. Configure GitHub repository variables

In GitHub:
`Settings -> Secrets and variables -> Actions -> Variables`

Create:

| Variable | Value |
|---|---|
| `AWS_ROLE_TO_ASSUME` | Full ARN of your existing GitHub OIDC role, e.g. `arn:aws:iam::123456789012:role/GitHubActionsRole` |
| `TF_STATE_BUCKET` | Exact S3 state bucket name created above |

No AWS access-key secrets are required. Keep the OIDC trust policy restricted
to your repository and deployment branch. The GitHub role is the Terraform
deployer; the Lambda execution role is a separate role created by Terraform.

See `ci/README.md` for the deployment permissions required by the existing role.

## 3. Check model access

In the AWS console, open Amazon Bedrock in `us-east-1`. Confirm that
`amazon.nova-lite-v1:0` is available to your account and complete any model
access or terms prompts. Do not configure cross-Region inference.

## 4. Deploy through GitHub Actions

Push this repository to the branch allowed by your OIDC trust policy.

Open:
`GitHub -> Actions -> Deploy Bedrock serverless API -> Run workflow`

The workflow always runs Terraform init, format, validate, and plan.
It uploads the plan as a short-lived artifact. **Leave `confirm_apply` unchecked
for a plan-only run.** Review the plan. Run the workflow again with
`confirm_apply` checked only when you are ready to create the resources.

The workflow does not invoke Bedrock, so deployment itself does not spend model
tokens. The first API request does.

After apply, the workflow prints the API URL. Terraform output can also be read
from a local checkout after configuring the same backend:

```powershell
cd terraform
terraform init -backend-config="bucket=YOUR-BUCKET" -backend-config="region=us-east-1"
terraform output -raw api_url
```

## 5. Give your API caller permission

The route uses IAM authorization, not public unauthenticated access. The IAM
identity used by your client must have `execute-api:Invoke` on the exact ARN
returned by:

```powershell
terraform output -raw api_invoke_arn
```

Attach a policy like this to the IAM user/role you use for local testing,
replacing the resource with the exact output ARN:

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Action": "execute-api:Invoke",
    "Resource": "PASTE_EXACT_api_invoke_arn_OUTPUT_HERE"
  }]
}
```

Do not grant `execute-api:Invoke` to `*` or make the route public.

## 6. Invoke the API from Windows PowerShell

From the repository root:

```powershell
python -m pip install -r client/requirements.txt

$env:AWS_REGION = "us-east-1"
$env:BEDROCK_API_URL = "PASTE_API_URL_OUTPUT_HERE"

python client/invoke.py --prompt "Explain Amazon Bedrock in simple terms."
```

The client uses your normal AWS credential chain and signs the request with
SigV4. Configure credentials using an IAM role/profile with the invoke policy.
Do not paste AWS access keys into source files or GitHub.

Expected response shape:

```json
{
  "answer": "Amazon Bedrock is ...",
  "model_id": "amazon.nova-lite-v1:0",
  "usage": {
    "inputTokens": 10,
    "outputTokens": 50
  }
}
```

Exact token counts and wording will vary.

## 7. Cost and safety controls

- One region only: `us-east-1`.
- Direct model invocation, no cross-Region inference.
- IAM-protected API (SigV4 required).
- API Gateway default route throttle: 2 requests/second, burst 3.
- Lambda reserved concurrency: 2.
- Maximum prompt length: 4,000 characters.
- Maximum model output: 300 tokens.
- Lambda logs retained for 7 days.
- No VPC/NAT, EC2, OpenSearch, database, custom domain, or provisioned throughput.
- No Bedrock call runs during Terraform deployment.

These controls reduce accidental usage but are not a hard spending cap. Set
billing alerts or project spend controls in AWS where available, and inspect
the Billing/credits dashboard after tests. Bedrock inference charges depend on
model and token usage.

## 8. Destroy the application

Use the same backend bucket and AWS region. From a local checkout with AWS
credentials that have Terraform deployment permissions:

```powershell
cd terraform
terraform init -backend-config="bucket=YOUR-BUCKET" -backend-config="region=us-east-1"
terraform destroy
```

Review the destroy plan and confirm. This removes the API, Lambda function,
Lambda execution role/policies, and Lambda log group.

The separately bootstrapped S3 state bucket is not removed. Keep it until
`terraform destroy` completes successfully. If you also want to remove the
state bucket, first ensure the state is no longer needed, then empty and delete
it separately.

## Troubleshooting

- `AccessDenied` from API Gateway: add `execute-api:Invoke` to the identity
  whose credentials the client uses, scoped to the Terraform output ARN.
- `403` from API Gateway: confirm the client uses SigV4, service name
  `execute-api`, the correct region, and an IAM identity with invoke permission.
- Bedrock `AccessDenied`: verify the model is available in this region, model
  terms/access are accepted, and Lambda's role policy is present. Also check
  account-level restrictions and service control policies.
- `ValidationException` or model-not-found: confirm model ID and region.
- Terraform `iam:PassRole` denied: grant the GitHub OIDC deployer permission to
  pass only the `${project_name}-lambda-exec` role to `lambda.amazonaws.com`.
- Terraform S3 lock errors: ensure the deployer can read/write/delete the
  `.tflock` object under the configured state key.
