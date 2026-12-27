# =============================================================================
# File   : live/preprod/me-central-1/01-network/terraform.tfvars
# Purpose: Values for 01-network: VPC CIDR, Availability Zones and subnet ranges.
#          Edit the values marked below before the first apply.
# =============================================================================

environment = "preprod"
region      = "me-central-1"
region_code = "mec1"

# Role Terraform assumes (output terraform_role_arn of /bootstrap).
terraform_role_arn = "arn:aws:iam::999999999999:role/nextgen-terraform"

# Check with the network team that 10.30.0.0/16 is free (no overlap with
# other VPCs, VPN or on-premises ranges) before applying.
vpc_cidr = "10.30.0.0/16"
azs      = ["me-central-1a", "me-central-1b", "me-central-1c"]

# /19 private subnets: prefix delegation hands out IPs in /28 blocks.
private_subnet_cidrs  = ["10.30.0.0/19", "10.30.32.0/19", "10.30.64.0/19"]
public_subnet_cidrs   = ["10.30.96.0/24", "10.30.97.0/24", "10.30.98.0/24"]
database_subnet_cidrs = ["10.30.100.0/24", "10.30.101.0/24", "10.30.102.0/24"]

# One NAT gateway per AZ: losing an AZ does not cut the others off.
single_nat_gateway = false
