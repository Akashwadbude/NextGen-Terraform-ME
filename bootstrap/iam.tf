# =============================================================================
# File   : bootstrap/iam.tf
# Purpose: The IAM role that Terraform runs as for every stack under live/.
#
# WHO USES IT:
#   Jenkins agents (and admins on a laptop via SSO) start with their own identity,
#   then ASSUME this role. Every stack does that through:
#     - providers.tf       provider "aws" { assume_role { role_arn = var.terraform_role_arn } }
#     - ../backend.hcl     assume_role = { role_arn = ... }   (to read/write state)
#     - data.tf            terraform_remote_state ... assume_role (to read other stacks' state)
#   No access keys are stored anywhere: STS hands out temporary credentials.
#
# ONE PER ACCOUNT: IAM is global, so create it once per AWS account. When you run
# bootstrap again for a second Region in the same account, set
# create_terraform_role = false in terraform.tfvars.
# =============================================================================

# Who may assume the role. The jenkins-agent role from jenkins.tf is added automatically in the
# nonprod account; list the admins' SSO role here, because the first applies run from a laptop.
# Value: terraform.tfvars.
variable "terraform_runner_arns" {
  description = "IAM principals allowed to assume the Terraform role: the DevOps SSO role, and in the live account also the nonprod jenkins-agent role."
  type        = list(string)

  validation {
    condition     = length(var.terraform_runner_arns) > 0
    error_message = "Add at least one principal (e.g. the DevOps SSO role), or nobody can run Terraform."
  }
}

# false for the second Region of the same account (the role already exists).
variable "create_terraform_role" {
  description = "Create the account-wide Terraform role. Set false when bootstrapping another Region of the same account."
  type        = bool
  default     = true
}

# The role itself. Everyone reaches it from another role (role chaining), and AWS limits such
# sessions to 1 hour. Longer applies still work: the AWS provider renews its session itself.
resource "aws_iam_role" "terraform" {
  count = var.create_terraform_role ? 1 : 0

  name                 = local.terraform_role_name
  description          = "Assumed by Jenkins and admins to run Terraform for NextGen infrastructure."
  assume_role_policy   = data.aws_iam_policy_document.terraform_assume.json
  max_session_duration = 3600
}

# Everything except IAM, Organizations and account settings: VPC, EKS, ECR, RDS,
# EFS, ACM, KMS, CloudWatch, S3 (including the state bucket) and so on.
resource "aws_iam_role_policy_attachment" "terraform_power_user" {
  count = var.create_terraform_role ? 1 : 0

  role       = aws_iam_role.terraform[0].name
  policy_arn = "arn:aws:iam::aws:policy/PowerUserAccess"
}

resource "aws_iam_role_policy" "terraform_iam" {
  count = var.create_terraform_role ? 1 : 0

  name   = "manage-nextgen-iam"
  role   = aws_iam_role.terraform[0].id
  policy = data.aws_iam_policy_document.terraform_iam.json
}

# Put this ARN in every stack's terraform.tfvars (terraform_role_arn) and in
# live/*/backend.hcl (assume_role).
output "terraform_role_arn" {
  description = "Role every stack assumes. Copy into terraform_role_arn and backend.hcl."
  value       = "arn:aws:iam::${local.account_id}:role/${local.terraform_role_name}"
}
