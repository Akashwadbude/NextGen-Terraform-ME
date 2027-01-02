# =============================================================================
# File   : modules/private-host/variables.tf
# Purpose: Inputs of the private-host module.
# =============================================================================

variable "name" {
  description = "Machine name, e.g. nextgen-nonprod-mec1-access-host."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID."
  type        = string
}

variable "subnet_id" {
  description = "Private subnet with a route out through the NAT gateway."
  type        = string
}

variable "cluster_security_group_id" {
  description = "EKS cluster security group, opened to this machine on 443."
  type        = string
}

variable "instance_type" {
  description = "x86_64 instance type."
  type        = string
}

variable "instance_profile_name" {
  description = "IAM instance profile. Its role needs AmazonSSMManagedInstanceCore."
  type        = string
}

variable "disk_size_gb" {
  description = "Root disk size in GB."
  type        = number
  default     = 10
}

variable "user_data" {
  description = "Setup script for the first boot. Changing it replaces the machine."
  type        = string
  default     = null
}

variable "tags" {
  description = "Extra tags."
  type        = map(string)
  default     = {}
}
