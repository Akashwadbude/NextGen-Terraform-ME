# =============================================================================
# File   : modules/private-host/main.tf
# Purpose: private-host module: one EC2 machine in a private subnet that can reach the private
#          Kubernetes API. No public IP, no SSH key, no inbound rule: people open a shell or a
#          tunnel on it through SSM Session Manager. Used for the access host and the Jenkins agent.
# =============================================================================

# Firewall: nothing may connect in. Out: HTTPS only (AWS APIs, package downloads, Jenkins, Git).
resource "aws_security_group" "this" {
  name        = "${var.name}-sg"
  description = "${var.name}: no inbound, HTTPS outbound"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = "${var.name}-sg" })
}

resource "aws_vpc_security_group_egress_rule" "https" {
  security_group_id = aws_security_group.this.id
  description       = "HTTPS out (AWS APIs, downloads, Kubernetes API)"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

# The cluster's own security group lets this machine reach the private Kubernetes API.
resource "aws_vpc_security_group_ingress_rule" "kubernetes_api" {
  security_group_id            = var.cluster_security_group_id
  description                  = "Kubernetes API from ${var.name}"
  referenced_security_group_id = aws_security_group.this.id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
}

# The machine. Amazon Linux 2023 has the SSM agent built in.
resource "aws_instance" "this" {
  ami                         = data.aws_ssm_parameter.al2023.insecure_value
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.this.id]
  associate_public_ip_address = false
  iam_instance_profile        = var.instance_profile_name
  user_data                   = var.user_data
  user_data_replace_on_change = true # setup runs only on first boot, so a change needs a new machine

  metadata_options {
    http_tokens                 = "required" # IMDSv2 only
    http_put_response_hop_limit = 1          # containers on this machine cannot take its IAM role
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = var.disk_size_gb
    encrypted   = true
  }

  tags        = merge(var.tags, { Name = var.name })
  volume_tags = merge(var.tags, { Name = var.name })

  # A newer image is not a reason to replace the machine in the middle of other work.
  # To move to the newest image: terraform apply -replace='module.<name>.aws_instance.this'
  lifecycle {
    ignore_changes = [ami]
  }

  # Setup downloads packages on first boot, so the way out must exist first.
  depends_on = [aws_vpc_security_group_egress_rule.https]
}
