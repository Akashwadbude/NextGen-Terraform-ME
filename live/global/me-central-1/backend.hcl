# =============================================================================
# File   : live/global/me-central-1/backend.hcl
# Purpose: WHERE the state of every stack under live/global/me-central-1/ is stored.
#
# Passed on the command line:  terraform init -backend-config=../backend.hcl
# Together with the key in ecr/versions.tf it gives the state file's full address:
#   s3://<bucket below>/global/me-central-1/ecr/terraform.tfstate
#
# ECR lives in the NONPROD account. Replace 123456789012 with its account ID
# (bucket = output "state_bucket_name" of /bootstrap).
# =============================================================================
bucket       = "nextgen-tfstate-123456789012-mec1"
region       = "me-central-1"
encrypt      = true
use_lockfile = true # S3-native lock: a second plan/apply waits

# Read and write state as the nextgen-terraform role, not the caller's own identity.
assume_role = {
  role_arn = "arn:aws:iam::123456789012:role/nextgen-terraform"
}
