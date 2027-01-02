# =============================================================================
# File   : modules/platform-addons/variables.tf
# Purpose: Inputs of the platform-addons module: cluster details and pinned chart versions.
# =============================================================================

variable "name" {
  description = "Name prefix, e.g. nextgen-nonprod-mec1."
  type        = string
}

variable "cluster_name" {
  description = "EKS cluster name."
  type        = string
}

variable "vpc_id" {
  description = "VPC of the cluster (the load balancer controller needs it)."
  type        = string
}

variable "oidc_provider_arn" {
  description = "Cluster OIDC provider ARN."
  type        = string
}

variable "oidc_issuer_url" {
  description = "Cluster OIDC issuer URL."
  type        = string
}

variable "secrets_manager_prefix" {
  description = "Only secrets under this path can be read by External Secrets, e.g. nextgen/nonprod/."
  type        = string
}

variable "chart_versions" {
  description = "Pinned Helm chart versions. Upgrade them deliberately, one at a time."
  type = object({
    aws_load_balancer_controller = string
    cluster_autoscaler           = string
    external_secrets             = string
    metrics_server               = string
  })
}

variable "cluster_autoscaler_image_tag" {
  description = "Cluster Autoscaler image; its minor version must match the cluster's Kubernetes version, e.g. v1.36.2 for EKS 1.36."
  type        = string
}

variable "tags" {
  description = "Extra tags."
  type        = map(string)
  default     = {}
}

variable "environment" {
  description = "Environment tier, put as a label on the application namespaces."
  type        = string
}

variable "app_namespaces" {
  description = "Application namespaces to create; only these may use the ClusterSecretStore."
  type        = list(string)
}
