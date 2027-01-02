# =============================================================================
# File   : live/nonprod/me-central-1/02a-access/main.tf
# Purpose: Stack 02a-access: the two ways to reach the private Kubernetes API.
#            access host    people: kubectl from a laptop, through an SSM tunnel (scripts/kube-tunnel.sh)
#            Jenkins agent  pipelines: runs the Terraform jobs (label "terraform")
#
# Apply after 02-eks and before 03-platform, from a laptop. It is deliberately not in the
# Jenkinsfile: a job here could replace the machine it is running on.
# =============================================================================

# ---------------------------------------------------------------- access host
# The access host's own role: SSM only. It cannot call any other AWS API, and has no
# Kubernetes rights. Whoever uses the tunnel signs in to Kubernetes as themselves.
resource "aws_iam_role" "access_host" {
  name               = "${local.name}-role-access-host"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume.json
  tags               = local.tags
}

resource "aws_iam_role_policy_attachment" "access_host_ssm" {
  role       = aws_iam_role.access_host.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "access_host" {
  name = aws_iam_role.access_host.name
  role = aws_iam_role.access_host.name
  tags = local.tags
}

module "access_host" {
  source = "../../../../modules/private-host"

  name                      = "${local.name}-access-host"
  vpc_id                    = local.network.vpc_id
  subnet_id                 = local.network.private_subnet_ids[0]
  cluster_security_group_id = local.eks.cluster_security_group_id
  instance_type             = var.access_host_instance_type
  instance_profile_name     = aws_iam_instance_profile.access_host.name
  tags                      = local.tags
}

# ---------------------------------------------------------------- Jenkins agent
# Holds the secret the agent uses to sign in to the Jenkins controller. Terraform creates it
# empty, so the value never reaches code or state. Setting it: see the README.
resource "aws_secretsmanager_secret" "jenkins_agent" {
  name        = "${var.company}/jenkins/${var.jenkins_agent_name}"
  description = "Secret of the Jenkins node ${var.jenkins_agent_name}"
  tags        = local.tags
}

# The agent. Its role (jenkins-agent) is created by bootstrap, because nextgen-terraform must
# not be able to change the role of the machine that runs it.
module "jenkins_agent" {
  source = "../../../../modules/private-host"

  name                      = "${local.name}-jenkins-agent"
  vpc_id                    = local.network.vpc_id
  subnet_id                 = local.network.private_subnet_ids[0]
  cluster_security_group_id = local.eks.cluster_security_group_id
  instance_type             = var.jenkins_agent_instance_type
  instance_profile_name     = var.jenkins_agent_instance_profile
  disk_size_gb              = var.jenkins_agent_disk_size_gb
  user_data = templatefile("${path.module}/templates/jenkins-agent.sh.tftpl", {
    region      = var.region
    jenkins_url = trimsuffix(var.jenkins_url, "/")
    agent_name  = var.jenkins_agent_name
    secret_id   = aws_secretsmanager_secret.jenkins_agent.name
    tools       = var.tool_versions
  })
  tags = local.tags
}
