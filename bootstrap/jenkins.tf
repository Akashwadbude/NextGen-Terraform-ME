# =============================================================================
# File   : bootstrap/jenkins.tf
# Purpose: The identity of the Jenkins agent: the jenkins-agent IAM role and its instance
#          profile. The machine that uses it is created later, by 02a-access.
#
# NONPROD ACCOUNT ONLY: the agent runs there and assumes roles in both accounts.
#
# WHY HERE and not in 02a-access:
#   - nextgen-terraform trusts this role, and AWS rejects a trust policy that names a role
#     that does not exist yet.
#   - Terraform jobs run as nextgen-terraform, which may only change nextgen-* roles. This
#     name is outside that, so a job cannot give its own agent more rights.
# =============================================================================

variable "create_jenkins_agent_role" {
  description = "Create the jenkins-agent role and instance profile. true in the nonprod account only."
  type        = bool
  default     = false
}

variable "jenkins_target_account_ids" {
  description = "Other accounts where the agent may assume the Terraform and deployer roles (the live account). Its own account is always included."
  type        = list(string)
  default     = []
}

resource "aws_iam_role" "jenkins_agent" {
  count = var.create_jenkins_agent_role ? 1 : 0

  name               = "jenkins-agent"
  description        = "Identity of the Jenkins agent. Can only assume the Terraform and deployer roles."
  assume_role_policy = data.aws_iam_policy_document.jenkins_agent_assume.json
}

resource "aws_iam_role_policy" "jenkins_agent" {
  count = var.create_jenkins_agent_role ? 1 : 0

  name   = "assume-nextgen-roles"
  role   = aws_iam_role.jenkins_agent[0].id
  policy = data.aws_iam_policy_document.jenkins_agent.json
}

# Lets admins open a shell on the agent through SSM Session Manager (no SSH).
resource "aws_iam_role_policy_attachment" "jenkins_agent_ssm" {
  count = var.create_jenkins_agent_role ? 1 : 0

  role       = aws_iam_role.jenkins_agent[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "jenkins_agent" {
  count = var.create_jenkins_agent_role ? 1 : 0

  name = aws_iam_role.jenkins_agent[0].name
  role = aws_iam_role.jenkins_agent[0].name
}

output "jenkins_agent_role_arn" {
  description = "Put this in jenkins_agent_role_arns (02-eks) and in terraform_runner_arns of live.tfvars."
  value       = try(aws_iam_role.jenkins_agent[0].arn, null)
}

output "jenkins_agent_instance_profile" {
  description = "Instance profile for 02a-access."
  value       = try(aws_iam_instance_profile.jenkins_agent[0].name, null)
}
