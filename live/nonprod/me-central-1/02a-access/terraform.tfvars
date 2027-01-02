# =============================================================================
# File   : live/nonprod/me-central-1/02a-access/terraform.tfvars
# Purpose: Values for 02a-access: the access host and the Jenkins agent.
#          Edit the values marked below before the first apply.
# =============================================================================

environment = "nonprod"
region      = "me-central-1"
region_code = "mec1"

state_bucket = "nextgen-tfstate-123456789012-mec1" # same as ../backend.hcl

# Role Terraform assumes (output terraform_role_arn of /bootstrap).
terraform_role_arn = "arn:aws:iam::123456789012:role/nextgen-terraform"

# ASSUMPTION: a Jenkins controller already runs somewhere the agent can reach over HTTPS.
# The agent calls the controller, never the other way round.
jenkins_url        = "https://jenkins.tt.cloud"
jenkins_agent_name = "nonprod-mec1-terraform" # create a node with this name and the label "terraform"

# Keep kubectl on the cluster's minor version (kubernetes_version in 02-eks).
tool_versions = {
  terraform = "1.17.3"
  tflint    = "0.66.0"
  kubectl   = "1.36.8"
}
