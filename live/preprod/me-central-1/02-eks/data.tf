# =============================================================================
# File   : live/preprod/me-central-1/02-eks/data.tf
# Purpose: Reads the 01-network outputs (VPC and subnet IDs).
# =============================================================================

# Outputs of 01-network (VPC and subnet IDs), read from the S3 state bucket.
data "terraform_remote_state" "network" {
  backend = "s3"
  # assume_role: read the other stack's state as the nextgen-terraform role (when set).
  config = merge(
    {
      bucket = var.state_bucket
      key    = "preprod/me-central-1/01-network/terraform.tfstate"
      region = var.region
    },
    var.terraform_role_arn == null ? {} : { assume_role = { role_arn = var.terraform_role_arn } },
  )
}

# Trust policy: only the Jenkins agent roles listed in tfvars may assume the deployer role.
data "aws_iam_policy_document" "jenkins_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "AWS"
      identifiers = var.jenkins_agent_role_arns
    }
  }
}

# Deployer permissions: look up the cluster endpoint, nothing else. Images are built once
# in nonprod and promoted, so this role cannot push to ECR; the nodes pull from the
# nonprod account's registry (pull_account_ids in live/global/me-central-1/ecr).
# What it may do INSIDE the cluster is set by the access entry in locals.tf.
data "aws_iam_policy_document" "jenkins" {
  statement {
    sid       = "DescribeCluster"
    actions   = ["eks:DescribeCluster"]
    resources = [module.eks.cluster_arn]
  }
}
