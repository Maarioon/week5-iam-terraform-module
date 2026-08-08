terraform {
  required_providers { aws = { source = "hashicorp/aws", version = "~> 5.0" } }
}
provider "aws" { region = "us-east-1" }

# Example: a Lambda that only needs to write objects to one specific
# S3 bucket - the module produces a role with EXACTLY that permission,
# nothing more.
module "receipt_processor_role" {
  source          = "../modules/lambda-execution-role"
  role_name       = "bootcamp_lambda_role"
  allowed_actions = ["s3:PutObject"]
  resource_arns   = ["arn:aws:s3:::REPLACE_WITH_YOUR_BUCKET_NAME/*"]
}

output "role_arn" {
  value = module.receipt_processor_role.role_arn
}
