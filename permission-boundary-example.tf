# ------------------------------------------------------------------
# Permission Boundaries: setting a "maximum ceiling" for what a role
# can do, even if its regular policy grants Administrator access.
# This is a SEPARATE concept from the role's own policy (in main.tf) -
# a boundary caps what's POSSIBLE, the role's policy grants what's
# ACTUALLY allowed, and the effective permission is the intersection
# of the two.
# ------------------------------------------------------------------

resource "aws_iam_policy" "lambda_permission_boundary" {
  name = "LambdaMaximumPermissionBoundary"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "DenyIAMAndOrganizationsRegardlessOfRolePolicy"
        Effect = "Deny"
        Action = [
          "iam:CreateUser", "iam:DeleteUser", "iam:CreateAccessKey",
          "iam:AttachUserPolicy", "iam:PutUserPolicy",
          "organizations:*", "account:*"
        ]
        Resource = "*"
      },
      {
        Sid      = "AllowEverythingElseUpToThisCeiling"
        Effect   = "Allow"
        Action   = "*"
        Resource = "*"
      }
    ]
  })
}

# Example: applying the boundary to a role. Even if this role's own
# policy were accidentally broadened to AdministratorAccess later, it
# could STILL never create IAM users or touch Organizations settings -
# the boundary caps it regardless.
resource "aws_iam_role" "boundary_demo_role" {
  name                 = "BoundaryDemoRole"
  permissions_boundary = aws_iam_policy.lambda_permission_boundary.arn

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}
