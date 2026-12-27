# Remote state for every preprod stack in me-central-1.
# Replace 999999999999 with the NextGen LIVE AWS account ID
# (the bucket is created by /bootstrap with live.tfvars).
bucket       = "nextgen-tfstate-999999999999-mec1"
region       = "me-central-1"
encrypt      = true
use_lockfile = true

# Read and write state as the nextgen-terraform role (output terraform_role_arn of /bootstrap).
assume_role = {
  role_arn = "arn:aws:iam::999999999999:role/nextgen-terraform"
}
