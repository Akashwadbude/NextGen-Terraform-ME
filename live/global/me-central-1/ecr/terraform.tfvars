# =============================================================================
# File   : live/global/me-central-1/ecr/terraform.tfvars
# Purpose: THE VALUES for the global ECR stack. This is the file you edit.
#
# HOW IT IS USED:
#   Terraform loads terraform.tfvars automatically on plan/apply (no flag needed).
#   Each line below fills the variable of the same name:
#     environment, region, region_code -> declared in variables-common.tf
#     repositories                     -> declared in main.tf
#
# TO ADD A NEW APPLICATION MODULE: add its name to "repositories" and run plan.
#   The plan shows 2 new resources (the repository and its lifecycle policy).
# =============================================================================

# -> variable "environment" (variables-common.tf) -> Environment tag
environment = "global"

# -> variable "region" (variables-common.tf) -> providers.tf: repositories are created here
region = "me-central-1"

# -> variable "region_code" (variables-common.tf)
region_code = "mec1"

# -> variable "terraform_role_arn" (variables-common.tf) -> providers.tf assume_role
#    The role Terraform runs as (output terraform_role_arn of /bootstrap).
terraform_role_arn = "arn:aws:iam::123456789012:role/nextgen-terraform"

# -> variable "repositories" (main.tf)
#    -> module "ecr" { repositories = var.repositories }
#    -> modules/ecr/variables.tf  variable "repositories"
#    -> modules/ecr/main.tf  aws_ecr_repository.this, for_each: ONE repository per name
#    Each name becomes "nextgen/<name>", e.g. nextgen/com.tetsh.payer.
#    Names must be lowercase (ECR rule); spaces become hyphens.
repositories = [
  # be server (.NET 8)
  "com.tetsh.payer",
  "com.tetsh.fileservice",
  "com.tetsh.product",
  "com.tetsh.notification",
  "com.tetsh.queuing",
  "com.tetsh.policy",
  "com.tetsh.paymentorder",
  "com.tetsh.beneficiary",
  "com.tetsh.pio",
  "com.tetsh.network",
  "com.tetsh.inquiry",
  "com.tetsh.inboundservice",
  "com.iris.pio.tool",
  "com.iris.pio.integration",
  # fe server
  "com.tetsh.claim",
  "com.tetsh.common",
  "com.iris.claim.bff",
  "com.iris.uiam.bff",
  "textanalysisapi", # Python
  "tetshboportal",   # front end
  # care server
  "care",
  "care-hdc",
  "caresettings",
  "care-manager",
  "com.tetsh.ocr", # Python
]

# -> variable "pull_account_ids" (main.tf) -> modules/ecr repository policy
#    The LIVE account (pre-prod and prod clusters) may pull images, never push.
#    EDIT: replace 999999999999 with the live account ID (AWS rejects unknown accounts).
pull_account_ids = ["999999999999"]

# replication_regions is not set, so it keeps its default [] (see main.tf): every
# cluster runs in me-central-1 and pulls from this registry.
