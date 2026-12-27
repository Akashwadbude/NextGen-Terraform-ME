# =============================================================================
# File   : bootstrap/live.tfvars
# Purpose: Bootstrap for the LIVE account (pre-prod and prod): its own state bucket
#          and its own nextgen-terraform role.
#
# Sign in to the LIVE account first, then use a separate workspace so the nonprod
# bootstrap state is untouched:
#   terraform workspace new live
#   terraform apply -var-file=live.tfvars
# Values here override terraform.tfvars (which is also loaded).
# =============================================================================

region      = "me-central-1"
region_code = "mec1"

# The Jenkins agents run in the nonprod account and assume this role across accounts.
# Their own role also needs sts:AssumeRole on arn:aws:iam::<live account>:role/nextgen-terraform.
terraform_runner_arns = [
  "arn:aws:iam::123456789012:role/jenkins-agent",
]

create_terraform_role = true
