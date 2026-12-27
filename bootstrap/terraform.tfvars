# =============================================================================
# File   : bootstrap/terraform.tfvars
# Purpose: Bootstrap values for the NONPROD account (default workspace): state bucket
#          and Terraform role. The live account uses live.tfvars on top of this file.
#          Edit the values marked below before the first apply.
# =============================================================================

region      = "me-central-1"
region_code = "mec1"

# Who may assume the nextgen-terraform role (see iam.tf). Replace with real ARNs:
# the Jenkins agent role, and the DevOps SSO role for running Terraform by hand.
terraform_runner_arns = [
  "arn:aws:iam::123456789012:role/jenkins-agent",
  # "arn:aws:iam::123456789012:role/aws-reserved/sso.amazonaws.com/AWSReservedSSO_DevOpsAdmin_xxxx",
]

# Set false when running bootstrap for a second Region in the same account.
create_terraform_role = true
