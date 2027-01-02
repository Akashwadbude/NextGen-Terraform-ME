# =============================================================================
# File   : live/preprod/me-central-1/02-eks/terraform.tfvars
# Purpose: Values for 02-eks: Kubernetes version, node sizing, cluster access and namespaces.
#          Edit the values marked below before the first apply.
# =============================================================================

environment = "preprod"
region      = "me-central-1"
region_code = "mec1"

state_bucket = "nextgen-tfstate-999999999999-mec1" # same as ../backend.hcl

# Role Terraform assumes (output terraform_role_arn of /bootstrap).
terraform_role_arn = "arn:aws:iam::999999999999:role/nextgen-terraform"

# 1.36 is in standard support until 2 Aug 2027. Check before the first apply:
#   aws eks describe-cluster-versions --region me-central-1
kubernetes_version = "1.36"

# API endpoint stays private. Add the VPN and Jenkins agent CIDRs here.
endpoint_public_access = false
api_allowed_cidrs      = [] # e.g. ["10.0.0.0/16"]

# Sizing: 4 BUs x 25 modules x 2-3 replicas = 200-300 pods, plus headroom to lose an AZ.
# Planning figures: replace them with measured load.
node_groups = {
  general = {
    instance_types = ["m6i.2xlarge"] # 8 vCPU, 32 GiB
    capacity_type  = "ON_DEMAND"
    min_size       = 15
    max_size       = 30
    desired_size   = 15
    disk_size_gb   = 100
    max_pods       = 110
    labels         = { workload = "apps" }
  }
}

# Fill in the real IAM role ARNs before applying, for example:
#   "arn:aws:iam::999999999999:role/aws-reserved/sso.amazonaws.com/AWSReservedSSO_DevOpsAdmin_xxxx"
platform_admin_role_arns = []
developer_role_arns      = []
jenkins_agent_role_arns  = [] # the Jenkins agents run in the nonprod account, e.g. arn:aws:iam::123456789012:role/jenkins-agent

app_namespaces = [
  "preprod-uae", "preprod-ksa", "preprod-leb", "preprod-egy",
]
