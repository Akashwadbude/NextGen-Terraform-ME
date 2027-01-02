# =============================================================================
# File   : live/nonprod/me-central-1/02a-access/outputs.tf
# Purpose: Values people need to connect.
# =============================================================================

output "access_host_id" {
  description = "Instance scripts/kube-tunnel.sh connects through."
  value       = module.access_host.instance_id
}

output "jenkins_agent_id" {
  description = "Jenkins agent instance, for aws ssm start-session."
  value       = module.jenkins_agent.instance_id
}

output "jenkins_agent_secret_command" {
  description = "Stores the node's secret, shown by Jenkins when the node is created. Run it in bash. It asks for the secret, so nothing lands in the shell history."
  value       = "read -rsp 'Secret: ' S && aws secretsmanager put-secret-value --region ${var.region} --secret-id ${aws_secretsmanager_secret.jenkins_agent.name} --secret-string file://<(printf %s \"$S\"); unset S"
}
