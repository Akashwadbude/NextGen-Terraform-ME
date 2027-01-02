# =============================================================================
# File   : modules/private-host/data.tf
# Purpose: Looks up the newest Amazon Linux 2023 image.
# =============================================================================

data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}
