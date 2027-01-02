# =============================================================================
# File   : live/nonprod/me-central-1/02a-access/variables.tf
# Purpose: Access inputs for this stack; values are in terraform.tfvars.
# =============================================================================

variable "state_bucket" {
  description = "S3 bucket holding Terraform state."
  type        = string
}

variable "access_host_instance_type" {
  description = "Access host size. It only forwards traffic, so the smallest is enough."
  type        = string
  default     = "t3.micro"
}

variable "jenkins_url" {
  description = "Jenkins controller URL on HTTPS port 443, e.g. https://jenkins.tt.cloud."
  type        = string

  validation {
    condition     = can(regex("^https://[A-Za-z0-9.-]+(/[A-Za-z0-9._/-]*)?$", var.jenkins_url))
    error_message = "jenkins_url must start with https:// and use port 443: the agent may only call out on 443."
  }
}

variable "jenkins_agent_name" {
  description = "Name of the node in Jenkins. Must match exactly."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9-]+$", var.jenkins_agent_name))
    error_message = "Use letters, digits and hyphens only."
  }
}

variable "jenkins_agent_instance_profile" {
  description = "Instance profile created by bootstrap (output jenkins_agent_instance_profile)."
  type        = string
  default     = "jenkins-agent"
}

variable "jenkins_agent_instance_type" {
  description = "Jenkins agent size."
  type        = string
  default     = "t3.large"
}

variable "jenkins_agent_disk_size_gb" {
  description = "Jenkins agent disk: workspaces and provider downloads."
  type        = number
  default     = 50
}

variable "tool_versions" {
  description = "Versions installed on the agent. Changing one replaces the agent."
  type = object({
    terraform = string
    tflint    = string
    kubectl   = string
  })
}
