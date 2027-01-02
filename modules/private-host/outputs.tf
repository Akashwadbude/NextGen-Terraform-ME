# =============================================================================
# File   : modules/private-host/outputs.tf
# Purpose: Values the calling stack needs.
# =============================================================================

output "instance_id" {
  description = "Instance ID, for aws ssm start-session."
  value       = aws_instance.this.id
}
