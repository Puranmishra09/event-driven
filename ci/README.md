# Permissions required by the existing GitHub OIDC role

The existing role referenced by `AWS_ROLE_TO_ASSUME` is the Terraform deployer.
Its trust policy should restrict GitHub OIDC to your repository and intended
branch/environment. Do not trust every repository.

Grant this role permissions for the operations in this project. For least
privilege, scope S3 actions to your state bucket and `iam:PassRole` to the
Lambda execution role ARN. The Terraform role also needs IAM role management
for the Lambda role, Lambda/API Gateway management, and CloudWatch log-group
management. AWS IAM permission boundaries or account SCPs can further restrict
these permissions.

Suggested action groups (scope resource ARNs where the service supports it):

- State bucket: `s3:ListBucket` on the bucket; `s3:GetObject`,
  `s3:PutObject`, `s3:DeleteObject` on
  `arn:aws:s3:::YOUR_BUCKET/bedrock-serverless-api/*`.
  Terraform S3 lockfile uses a `.tflock` object.
- IAM: `iam:CreateRole`, `iam:GetRole`, `iam:DeleteRole`,
  `iam:TagRole`, `iam:UntagRole`, `iam:PutRolePolicy`,
  `iam:GetRolePolicy`, `iam:DeleteRolePolicy`, `iam:ListRolePolicies`,
  `iam:PassRole`. Scope role resources to
  `arn:aws:iam::ACCOUNT_ID:role/bedrock-serverless-api-*`; scope
  `iam:PassRole` to the Lambda execution role and use
  `iam:PassedToService = lambda.amazonaws.com` where supported.
- Lambda: create, get, update, delete, add/remove permission, get policy,
  list/tag/untag resources. Scope to the function name prefix where possible.
- API Gateway v2: `apigateway:GET`, `POST`, `PUT`, `PATCH`, `DELETE`.
  API Gateway control-plane IAM action scoping is less granular for some
  operations; use the narrowest supported API resource ARN.
- CloudWatch Logs: create/describe/delete log group, put retention policy,
  tag/untag resource. Scope to `/aws/lambda/bedrock-serverless-api-*`.

This deployer policy is intentionally not created by this project because it
must be granted to the pre-existing OIDC role by an administrator. Do not
give the Lambda execution role any of these deployment permissions.


## Policy template

`terraform-deployer-policy.json` is a starting policy document for the existing
GitHub OIDC role. Replace all `REPLACE_WITH_*` placeholders before attaching it.
It scopes the S3 state objects, Lambda execution role, Lambda function, and
CloudWatch log group to this project. API Gateway v2 control-plane actions use
`Resource: "*"` because the API Gateway control-plane authorization model is
less granular for these operations. Review the policy against your account's
IAM/SCP guardrails before attaching it. The policy is for the GitHub deployer,
not the Lambda runtime role.
