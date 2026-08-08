# ------------------------------------------------------------------
# The "Least Privilege" Module for a Lambda execution role, exactly
# following the curriculum's 3-resource pattern:
#   Resource 1: aws_iam_role              (the container)
#   Resource 2: aws_iam_policy             (the specific permissions)
#   Resource 3: aws_iam_role_policy_attachment  (the glue)
# ------------------------------------------------------------------

# Resource 1: The container - defines WHO can assume this role
# (the Trust Policy). Understanding AssumeRole: this is how the
# Lambda SERVICE itself (not a person) gains temporary credentials
# scoped to this role's permissions when it executes your function.
resource "aws_iam_role" "lambda_exec_role" {
  name = var.role_name

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

# Resource 2: The specific permissions - deliberately built from
# caller-provided variables rather than any built-in default, so this
# module can never accidentally grant more than what's explicitly
# requested (e.g. "s3:PutObject only", never "s3:*").
resource "aws_iam_policy" "lambda_permissions" {
  name = "${var.role_name}-permissions"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ExplicitlyRequestedPermissionsOnly"
        Effect   = "Allow"
        Action   = var.allowed_actions
        Resource = var.resource_arns
      }
    ]
  })
}

# Resource 3: The glue - attaches the permissions policy to the role.
# Kept as a SEPARATE resource from the role itself (rather than an
# inline policy) so the permissions can be versioned, reused, and
# reasoned about independently of the role's trust relationship.
resource "aws_iam_role_policy_attachment" "attach_permissions" {
  role       = aws_iam_role.lambda_exec_role.name
  policy_arn = aws_iam_policy.lambda_permissions.arn
}

# Optional: standard CloudWatch Logs permissions, kept as an explicit
# opt-in via a separate managed policy attachment rather than baked
# into the custom policy above, so the "requested permissions" policy
# stays a clean, minimal reflection of exactly what the caller asked for.
resource "aws_iam_role_policy_attachment" "basic_logging" {
  count      = var.enable_basic_logging ? 1 : 0
  role       = aws_iam_role.lambda_exec_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}
