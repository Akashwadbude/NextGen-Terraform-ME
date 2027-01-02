# =============================================================================
# File   : modules/irsa-role/locals.tf
# Purpose: Local values (names, tags and other computed values) used in this folder.
# =============================================================================

# Issuer URL without https://, as IAM condition keys expect it.
locals {
  issuer = replace(var.oidc_issuer_url, "https://", "")

  # Follows policy_json unless the caller says so explicitly (see variables.tf).
  attach_policy = var.attach_policy != null ? var.attach_policy : var.policy_json != null
}
