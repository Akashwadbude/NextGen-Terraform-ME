# =============================================================================
# File   : live/preprod/me-central-1/04-data/terraform.tfvars
# Purpose: Values for 04-data: database engine and the RDS instance size.
#          Edit the values marked below before the first apply.
# =============================================================================

environment = "preprod"
region      = "me-central-1"
region_code = "mec1"

state_bucket = "nextgen-tfstate-999999999999-mec1"

# Role Terraform assumes (output terraform_role_arn of /bootstrap).
terraform_role_arn = "arn:aws:iam::999999999999:role/nextgen-terraform"

# ASSUMPTION: PostgreSQL. Replace with the engine the application uses today,
# e.g. db_engine = "sqlserver-se", db_engine_version = "16.00", db_port = 1433,
# db_license_model = "license-included".
db_engine         = "postgres"
db_engine_version = "17"
db_port           = 5432

# Key = last part of the name: nextgen-preprod-mec1-rds-main. Sizes are planning figures.
databases = {
  main = {
    instance_class           = "db.m7g.large"
    allocated_storage_gb     = 100
    max_allocated_storage_gb = 500
    multi_az                 = true # standby in a second AZ, automatic failover
    backup_retention_days    = 14
  }
}
