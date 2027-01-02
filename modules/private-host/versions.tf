# =============================================================================
# File   : modules/private-host/versions.tf
# Purpose: Provider this module needs.
# =============================================================================

terraform {
  required_version = ">= 1.10"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}
