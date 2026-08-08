variable "role_name" {
  description = "Name for the IAM role"
  type        = string
}

variable "allowed_actions" {
  description = "The specific IAM actions this Lambda's execution role is allowed to perform (e.g. [\"s3:PutObject\"]). Kept explicit and minimal by design - this module refuses to default to a wildcard."
  type        = list(string)
}

variable "resource_arns" {
  description = "The specific resource ARNs allowed_actions apply to. Never defaults to '*' - callers must be explicit."
  type        = list(string)
}

variable "enable_basic_logging" {
  description = "Whether to attach standard CloudWatch Logs permissions (almost always true, but kept as an explicit opt-in rather than automatic)"
  type        = bool
  default     = true
}
