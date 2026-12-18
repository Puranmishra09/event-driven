# Adds a narrowly scoped inline policy to your EXISTING GitHub Actions role.
# Terraform does not create or modify the role's OIDC trust relationship.
resource "aws_iam_role_policy" "bedrock_invoke" {
  name = "bedrock-learning-invoke-policy"
  role = var.github_actions_role_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "InvokeSelectedBedrockModel"
        Effect   = "Allow"
        Action   = ["bedrock:InvokeModel"]
        Resource = "arn:${data.aws_partition.current.partition}:bedrock:${var.aws_region}::foundation-model/${var.model_id}"
      }
    ]
  })
}
