# =============================================================================
# File   : bootstrap/terraform.tfvars
# Purpose: Bootstrap values for the NONPROD account (default workspace): state bucket
#          and Terraform role. The live account uses live.tfvars on top of this file.
#          Edit the values marked below before the first apply.
# =============================================================================

region      = "me-central-1"
region_code = "mec1"

# Who may assume the nextgen-terraform role (see iam.tf): the DevOps SSO role, for running
# Terraform by hand. Replace with the real ARN. The jenkins-agent role is added automatically.
terraform_runner_arns = [
  "arn:aws:iam::123456789012:role/aws-reserved/sso.amazonaws.com/AWSReservedSSO_DevOpsAdmin_xxxx",
]

# The Jenkins agent runs in this account. It may also assume the roles in the live account.
create_jenkins_agent_role  = true
jenkins_target_account_ids = ["999999999999"]

# Set false when running bootstrap for a second Region in the same account.
create_terraform_role = true
