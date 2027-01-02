# =============================================================================
# File   : live/nonprod/me-central-1/02a-access/data.tf
# Purpose: Reads the outputs of 01-network and 02-eks from remote state.
# =============================================================================

# Outputs of 01-network (VPC and subnet IDs), read from the S3 state bucket.
data "terraform_remote_state" "network" {
  backend = "s3"
  # assume_role: read the other stack's state as the nextgen-terraform role (when set).
  config = merge(
    {
      bucket = var.state_bucket
      key    = "nonprod/me-central-1/01-network/terraform.tfstate"
      region = var.region
    },
    var.terraform_role_arn == null ? {} : { assume_role = { role_arn = var.terraform_role_arn } },
  )
}

# Outputs of 02-eks (cluster name, endpoint, OIDC, security group).
data "terraform_remote_state" "eks" {
  backend = "s3"
  # assume_role: read the other stack's state as the nextgen-terraform role (when set).
  config = merge(
    {
      bucket = var.state_bucket
      key    = "nonprod/me-central-1/02-eks/terraform.tfstate"
      region = var.region
    },
    var.terraform_role_arn == null ? {} : { assume_role = { role_arn = var.terraform_role_arn } },
  )
}

# Trust policy: only EC2 may hand out the access host's role.
data "aws_iam_policy_document" "ec2_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}
