# Event-Driven Order Processing (AWS + Terraform)

A modular, Terraform-managed sample application in `us-east-1`.

## Architecture

- API Gateway HTTP API receives order requests.
- Orders Lambda stores the order in DynamoDB and publishes an event to EventBridge.
- EventBridge routes order-created events to two SQS queues.
- Inventory and notification Lambdas consume their respective queues.
- Each SQS queue has a dead-letter queue (DLQ).
- CloudWatch log groups and DLQ alarms provide basic observability.

## Repository layout

```text
.
├── application/
│   ├── orders/handler.py
│   ├── inventory/handler.py
│   └── notifications/handler.py
├── terraform/
│   ├── backend.tf
│   ├── main.tf
│   ├── outputs.tf
│   ├── providers.tf
│   ├── variables.tf
│   ├── versions.tf
│   └── modules/
│       ├── api_gateway/
│       ├── dynamodb/
│       ├── eventbridge/
│       ├── iam/
│       ├── lambda/
│       ├── monitoring/
│       └── sqs/
└── .github/workflows/
    ├── terraform-plan.yml
    └── terraform-deploy.yml
```

## Prerequisites

- Terraform 1.10.5 or newer
- AWS account and permissions to create the resources in this project
- Existing S3 state bucket: `terraform-state-file-puran`
- GitHub OIDC role and repository secret `AWS_ROLE_ARN`

## Before first run

1. Confirm the S3 bucket `terraform-state-file-puran` exists in `us-east-1`.
2. Ensure bucket versioning and encryption are enabled. Consider enabling public access blocking.
3. Confirm the IAM role's trust policy matches the immutable GitHub OIDC subject for this repository:
   - Plan subject: `repo:Puranmishra09@109064029/event-driven@1500314777:ref:refs/heads/main`
   - Deploy subject: `repo:Puranmishra09@109064029/event-driven@1500314777:environment:production`
4. Update those subject values if the repository owner/repository IDs differ.
5. Review the Terraform plan and estimated AWS costs before applying.

The backend block intentionally contains the known bucket and region. Terraform backend initialization happens before normal Terraform variables are loaded.

## Local use

From the `terraform/` directory:

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan
```

To apply locally (not required if using the deploy workflow):

```bash
terraform apply
```

The first `terraform init` expects the remote state bucket to already exist. The state uses Terraform's native S3 lockfile (`use_lockfile = true`).

## GitHub Actions

Both workflows are manually triggered from the `main` branch.

- **Terraform Plan** creates and uploads a binary plan artifact (1-day retention).
- **Terraform Deploy** downloads a plan from a successful Plan workflow run and applies it after checking that the run was on `main` and matches the current commit.

Configure the GitHub repository secret:

- `AWS_ROLE_ARN` = ARN of the `github-actions-terraform` IAM role

Configure a GitHub environment named `production`. Optionally add required reviewers and restrict deployment branches to `main`.

For the deployment workflow, enter the run ID of a successful Terraform Plan run. The plan artifact is sensitive infrastructure data; keep access to repository Actions artifacts restricted.

## Application API example

After deployment, Terraform outputs `api_endpoint`.

```bash
curl -X POST "$API_ENDPOINT/orders" \
  -H "content-type: application/json" \
  -d '{"customer_id":"customer-123","items":[{"sku":"SKU-001","quantity":2}]}'
```

The sample is intentionally educational. Review IAM permissions, API authentication/throttling, data validation, encryption, retention, alarms, and operational controls before production use.

## Cleanup

After confirming you no longer need the resources:

```bash
cd terraform
terraform destroy
```

This removes application resources, not the separately managed Terraform state bucket.
