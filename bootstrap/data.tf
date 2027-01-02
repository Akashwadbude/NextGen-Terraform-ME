# =============================================================================
# File   : bootstrap/data.tf
# Purpose: Data sources: read-only lookups (account, Region, IAM policy documents, other stacks' state) used in this folder.
# =============================================================================

# Account ID, used to make the bucket name globally unique.
data "aws_caller_identity" "current" {}

# Bucket policy: refuse any request that is not over HTTPS.
data "aws_iam_policy_document" "tls_only" {
  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]
    resources = [
      aws_s3_bucket.state.arn,
      "${aws_s3_bucket.state.arn}/*",
    ]
    principals {
      type        = "*"
      identifiers = ["*"]
    }
    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

# Trust policy: only the listed principals may assume the role.
data "aws_iam_policy_document" "terraform_assume" {
  statement {
    actions = ["sts:AssumeRole", "sts:TagSession"]
    principals {
      type        = "AWS"
      identifiers = concat(var.terraform_runner_arns, aws_iam_role.jenkins_agent[*].arn)
    }
  }
}

# The IAM part, kept narrow: the stacks only create roles and policies named
# nextgen-* (cluster, node, flow-log, IRSA and Jenkins roles) and the EKS OIDC provider.
# Hardening for prod: also require a permissions boundary on the roles it creates,
# so this role can't create a role with more rights than it has.
data "aws_iam_policy_document" "terraform_iam" {
  statement {
    sid       = "ReadIam"
    actions   = ["iam:Get*", "iam:List*"]
    resources = ["*"]
  }

  statement {
    sid = "ManageNextgenRolesAndPolicies"
    actions = [
      "iam:CreateRole", "iam:DeleteRole", "iam:UpdateRole", "iam:UpdateAssumeRolePolicy",
      "iam:TagRole", "iam:UntagRole", "iam:PassRole",
      "iam:PutRolePolicy", "iam:DeleteRolePolicy",
      "iam:AttachRolePolicy", "iam:DetachRolePolicy",
      "iam:CreatePolicy", "iam:DeletePolicy", "iam:CreatePolicyVersion", "iam:DeletePolicyVersion",
      "iam:TagPolicy", "iam:UntagPolicy",
    ]
    resources = [
      "arn:aws:iam::${local.account_id}:role/${var.company}-*",
      "arn:aws:iam::${local.account_id}:policy/${var.company}-*",
    ]
  }

  # The access host in 02a-access needs its own instance profile.
  statement {
    sid = "ManageNextgenInstanceProfiles"
    actions = [
      "iam:CreateInstanceProfile", "iam:DeleteInstanceProfile",
      "iam:AddRoleToInstanceProfile", "iam:RemoveRoleFromInstanceProfile",
      "iam:TagInstanceProfile", "iam:UntagInstanceProfile",
    ]
    resources = ["arn:aws:iam::${local.account_id}:instance-profile/${var.company}-*"]
  }

  # Use the Jenkins agent's role on an EC2 machine, but not change the role.
  statement {
    sid       = "PassJenkinsAgentRole"
    actions   = ["iam:PassRole"]
    resources = ["arn:aws:iam::${local.account_id}:role/jenkins-agent"]
    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["ec2.amazonaws.com"]
    }
  }

  statement {
    sid = "ManageEksOidcProvider"
    actions = [
      "iam:CreateOpenIDConnectProvider", "iam:DeleteOpenIDConnectProvider",
      "iam:UpdateOpenIDConnectProviderThumbprint",
      "iam:TagOpenIDConnectProvider", "iam:UntagOpenIDConnectProvider",
      "iam:AddClientIDToOpenIDConnectProvider", "iam:RemoveClientIDFromOpenIDConnectProvider",
    ]
    resources = ["arn:aws:iam::${local.account_id}:oidc-provider/*"]
  }

  # EKS, RDS, ELB and Auto Scaling create their AWS service-linked roles on first use.
  statement {
    sid       = "ServiceLinkedRoles"
    actions   = ["iam:CreateServiceLinkedRole"]
    resources = ["*"]
  }
}

# Jenkins agent trust policy: only EC2 may hand out the role (through the instance profile).
data "aws_iam_policy_document" "jenkins_agent_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

# What the agent itself may do: become the Terraform role or a deployer role, and read its own
# Jenkins sign-in secret. Everything else happens through those roles.
data "aws_iam_policy_document" "jenkins_agent" {
  statement {
    sid     = "AssumeNextgenRoles"
    actions = ["sts:AssumeRole"]
    resources = flatten([
      for id in concat([local.account_id], var.jenkins_target_account_ids) : [
        "arn:aws:iam::${id}:role/${local.terraform_role_name}",
        "arn:aws:iam::${id}:role/${var.company}-*-role-jenkins-deployer",
      ]
    ])
  }

  statement {
    sid       = "ReadOwnJenkinsSecret"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = ["arn:aws:secretsmanager:*:${local.account_id}:secret:${var.company}/jenkins/*"]
  }
}
