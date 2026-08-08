# Week 5: AWS IAM & Infrastructure as Code (Terraform)

A reusable "Least Privilege" Terraform module for Lambda execution roles — moving from manual Console clicking to automated, scalable identity management, exactly following the 3-resource pattern (role, policy, attachment) plus a Permission Boundary example capping maximum possible access.

![Architecture Diagram](diagrams/architecture.svg)

---

## Table of Contents
- [Overview](#overview)
- [Goal](#goal)
- [Key Concepts](#key-concepts)
- [Architecture](#architecture)
- [Repository Structure](#repository-structure)
- [Prerequisites](#prerequisites)
- [Step-by-Step Deployment Guide](#step-by-step-deployment-guide)
- [Understanding AssumeRole](#understanding-assumerole)
- [Understanding Permission Boundaries](#understanding-permission-boundaries)
- [Testing the Module](#testing-the-module)
- [What You'll Learn](#what-youll-learn)
- [Possible Extensions](#possible-extensions)
- [Cleanup](#cleanup)
- [License](#license)

---

## Overview

This project builds the "Least Privilege" IAM module described in Week 5's hands-on lab: a Terraform module that deploys a specific IAM Role for a Lambda function, built from exactly three resources — `aws_iam_role` (the container), `aws_iam_policy` (the specific permissions), and `aws_iam_role_policy_attachment` (the glue). The module deliberately never defaults to a wildcard permission; callers must explicitly state which actions and which resource ARNs they need, so the generated role can never be broader than what was actually requested.

## Goal

Move from manually clicking through the IAM Console to define roles and policies, to defining identity as versioned, reviewable, repeatable code.

## Key Concepts

- **The Trust Policy & `AssumeRole`**: understanding how a Principal (a user or, in this case, the Lambda *service* itself) gains temporary credentials scoped to a role's permissions.
- **Permission Boundaries**: setting a maximum ceiling for what a role can ever do, regardless of what its regular attached policy grants — even Administrator access.
- **Identity Federation**: connecting external IdPs (like Okta or Google) to AWS — covered in depth in the companion [Zero-Trust Handshake](https://github.com/Maarioon/zero-trust-oidc-handshake) project.

## Architecture

```
Caller variables (allowed_actions, resource_arns)
        │
        ▼
Resource 1: aws_iam_role (trust policy: lambda.amazonaws.com)
        │
        ▼
Resource 2: aws_iam_policy (built from EXACTLY the caller's variables, no defaults)
        │
        ▼
Resource 3: aws_iam_role_policy_attachment (the glue)

[Separate, optional]: Permission Boundary caps the maximum possible access
```

See [`diagrams/architecture.svg`](diagrams/architecture.svg) for the visual version.

## Repository Structure

```
.
├── README.md
├── modules/
│   └── lambda-execution-role/
│       ├── main.tf              # The 3-resource pattern
│       ├── variables.tf
│       └── outputs.tf
├── examples/
│   └── s3-put-only-lambda/
│       └── main.tf              # Example: a role scoped to s3:PutObject on one bucket
└── permission-boundary-example.tf
```

## Prerequisites

- An AWS account with IAM permissions
- [Terraform](https://developer.hashicorp.com/terraform/install) v1.5+
- [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html), configured

## Step-by-Step Deployment Guide

1. Clone the repo:
   ```bash
   git clone https://github.com/Maarioon/week5-iam-terraform-module.git
   cd week5-iam-terraform-module/examples/s3-put-only-lambda
   ```
2. Edit `main.tf`'s `resource_arns` to point at a real bucket you own.
3. Deploy:
   ```bash
   terraform init
   terraform apply
   ```
4. Confirm the resulting role in the IAM Console has **exactly** `s3:PutObject` on that one bucket — nothing more, no wildcard.

## Understanding AssumeRole

The module's `aws_iam_role.lambda_exec_role` resource's `assume_role_policy` (its trust policy) states that the **Lambda service** (`lambda.amazonaws.com`) is the Principal allowed to assume this role. This is distinct from a human or another AWS account assuming a role (covered in the [Cross-Account Trust Bridge](https://github.com/Maarioon/week3-cross-account-trust-bridge) project) — here, AWS's own Lambda execution environment calls `sts:AssumeRole` internally every time your function runs, obtaining temporary credentials scoped to exactly the permissions this module grants.

## Understanding Permission Boundaries

[`permission-boundary-example.tf`](permission-boundary-example.tf) demonstrates a genuinely different concept from the role's own policy: a Permission Boundary is a **ceiling**, not a **grant**. The role's actual effective permissions are the intersection of what its attached policy allows AND what its boundary allows. In the example, even if `BoundaryDemoRole`'s own policy were later mistakenly broadened to `AdministratorAccess`, the attached boundary would still block it from ever creating IAM users or touching AWS Organizations — a structural safeguard against policy mistakes, not just a documentation convention.

## Testing the Module

1. Deploy the example, then try to have the resulting role perform an action **not** in its `allowed_actions` list (e.g., `s3:DeleteObject` when only `s3:PutObject` was granted) — confirm it's denied.
2. Deploy `permission-boundary-example.tf` and attempt (as an account admin, for testing) to attach `AdministratorAccess` to `BoundaryDemoRole`, then confirm that role still cannot call `iam:CreateUser` — the boundary holds even against an intentionally broadened policy.

## What You'll Learn

- The canonical 3-resource Terraform pattern for IAM roles (role, policy, attachment) and why keeping them as separate resources (rather than an inline policy) matters for reusability
- Building a module that structurally prevents overly-broad defaults by requiring explicit caller input
- The distinction between a role's granted permissions and its Permission Boundary ceiling
- How the Lambda service itself participates in `AssumeRole`, distinct from cross-account or federated identity use cases

## Possible Extensions

- Publish this module to a **private Terraform Registry** for reuse across your organization's Lambda functions
- Add **automated policy linting** (e.g. `tflint` with an AWS ruleset) that fails a PR if `allowed_actions` ever contains a wildcard
- Extend the module to support **ECS task roles** and **EC2 instance profiles** as alternative trust principals, via a `trusted_service` variable
- Combine with the [Week 2 RBAC](https://github.com/Maarioon/week2-rbac-authorization) project's role matrix as the source of truth for what `allowed_actions` should be per function

## Cleanup

```bash
cd examples/s3-put-only-lambda
terraform destroy
```

## License

This project is licensed under the MIT License — see [LICENSE](LICENSE) for details.
