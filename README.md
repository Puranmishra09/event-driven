# Bedrock + Terraform + GitHub Actions (OIDC)

This learning project adds permission to invoke one Amazon Bedrock foundation model
to an **existing GitHub Actions IAM role**, then runs a small Python test using
the runner's temporary OIDC credentials.

It does not create EC2, Lambda, OpenSearch, a VPC, or a Bedrock provisioned
throughput resource. Bedrock on-demand inference can still incur token charges.
Check your AWS Free account plan restrictions, credits, model availability, and
regional pricing before running the workflow.

## Important design notes

- GitHub Actions authenticates to AWS using OIDC; do not add AWS access keys.
- Terraform adds an inline policy to the existing role named in
  `AWS_GITHUB_ROLE_NAME`.
- The role's OIDC trust policy is not created or changed by this project.
- The S3 state bucket is a prerequisite and must be created separately.
- The workflow is manual (`workflow_dispatch`) to avoid accidental invocations.
- The default model is `amazon.nova-lite-v1:0` in `us-east-1`. Confirm it is
  available to your account in that region before running.
- Terraform's S3 lockfile feature requires a sufficiently recent Terraform CLI
  (this project requires 1.10+).

## 1. Prerequisites

You need:
1. An AWS account and an existing GitHub Actions OIDC IAM role.
2. Terraform 1.10+ and AWS CLI locally (optional but useful).
3. A globally unique S3 bucket name for Terraform state.
4. Permission for the GitHub Actions role to read/write the state bucket and
   manage the inline policy on itself.

The GitHub role needs at least:
- `iam:GetRole`
- `iam:GetRolePolicy`
- `iam:PutRolePolicy`
- `iam:DeleteRolePolicy`
- `iam:ListRolePolicies`
- `s3:ListBucket` on the state bucket
- `s3:GetObject`, `s3:PutObject`, and `s3:DeleteObject` for the state and
  `.tflock` objects under the configured state key
- Any permissions required by your organization's OIDC setup

An administrator may need to grant these permissions. AWS IAM policies,
permission boundaries, or organization SCPs can still deny the operation.

## 2. Create the S3 backend bucket once

Choose a globally unique bucket name. Example below is a placeholder; replace it.

For `us-east-1`:

```bash
aws s3api create-bucket \
  --bucket YOUR-UNIQUE-TF-STATE-BUCKET \
  --region us-east-1

aws s3api put-public-access-block \
  --bucket YOUR-UNIQUE-TF-STATE-BUCKET \
  --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

aws s3api put-bucket-versioning \
  --bucket YOUR-UNIQUE-TF-STATE-BUCKET \
  --versioning-configuration Status=Enabled

aws s3api put-bucket-encryption \
  --bucket YOUR-UNIQUE-TF-STATE-BUCKET \
  --server-side-encryption-configuration \
  '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
```

The commands above create a billable S3 bucket, although storage for a tiny state
file is usually small. Do not delete the bucket while Terraform state is needed.

## 3. Configure GitHub repository variables

In GitHub:
`Settings -> Secrets and variables -> Actions -> Variables`

Create these repository variables:

| Variable | Value |
|---|---|
| `AWS_ROLE_TO_ASSUME` | Full ARN of the existing OIDC role, e.g. `arn:aws:iam::123456789012:role/GitHubActionsRole` |
| `AWS_GITHUB_ROLE_NAME` | Role name only, e.g. `GitHubActionsRole` |
| `TF_STATE_BUCKET` | Your S3 state bucket name |

These are variables, not secrets. No AWS access key secrets are required.

Ensure the role's OIDC trust policy restricts the `sub` claim to your repository
and intended branch/environment. Do not trust all GitHub repositories.

## 4. Push the repository

Keep the directory structure:

```text
.github/workflows/deploy.yml
terraform/versions.tf
terraform/provider.tf
terraform/variables.tf
terraform/main.tf
terraform/outputs.tf
app/chatbot.py
app/requirements.txt
```

Commit and push to the branch allowed by your OIDC trust policy.

## 5. Run the workflow

In GitHub:
`Actions -> Deploy Bedrock learning project -> Run workflow`

Inspect the Terraform plan in the Actions log. It should add one inline IAM
role policy. It should not create infrastructure resources.

The final step makes one short Bedrock inference request. That request may incur
charges and requires model access in your account.

## 6. Run locally (optional)

After the workflow has successfully added the policy, configure local AWS
credentials using a suitable IAM identity that has `bedrock:InvokeModel` for
the selected model. Then:

```bash
python -m pip install -r app/requirements.txt
AWS_REGION=us-east-1 python app/chatbot.py "What is Amazon Bedrock?"
```

On Windows PowerShell:

```powershell
python -m pip install -r app/requirements.txt
$env:AWS_REGION = "us-east-1"
python app/chatbot.py "What is Amazon Bedrock?"
```

## 7. Cleanup

To remove the inline policy, run Terraform destroy using the same backend and
the same role name/region variables. For example, locally with credentials
that have the required IAM permissions:

```bash
cd terraform
terraform init -backend-config="bucket=YOUR-UNIQUE-TF-STATE-BUCKET"
terraform destroy -var="github_actions_role_name=YOUR_ROLE_NAME"
```

Keep the S3 bucket and state file until cleanup has completed. The S3 backend
bucket is not managed by this Terraform project and is not removed by destroy.

## Troubleshooting

- `AccessDenied` on `iam:PutRolePolicy`: the GitHub role needs permission to
  manage its inline policy; ask an administrator to grant it.
- `AccessDenied` on S3: check the bucket name, region, bucket policy, and role
  permissions for state and lockfile objects.
- `AssumeRoleWithWebIdentity` fails: check the OIDC provider, trust policy,
  repository/branch `sub`, and `id-token: write`.
- Model access or validation error: verify the model is available to your
  account in `us-east-1`, any required model terms are accepted, and the model
  ID is correct.
- Bedrock `AccessDenied`: check IAM policy, permission boundary, SCP, region,
  and model resource ARN.

## Cost safety

No hard spending cap is created by this repository. Bedrock inference is
usage-priced, and AWS credits have eligibility and expiration terms. Set billing
alerts separately, keep prompts/output small, and review actual charges.
