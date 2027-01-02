#!/usr/bin/env bash
# =============================================================================
# File   : scripts/preflight.sh
# Purpose: Lists what is still missing before an environment can be applied.
#          Read-only: it changes nothing in the repo or in AWS.
#
#   scripts/preflight.sh nonprod      (or: make preflight ENV=nonprod)
#
# Part 1 reads the files. Part 2 needs AWS credentials for that environment's account
# (aws sso login) and is skipped without them. Exit code 1 if anything says FAIL.
# =============================================================================
set -uo pipefail
cd "$(dirname "$0")/.." || exit 2

ENV="${1:-nonprod}"
REGION=me-central-1
DIR="live/$ENV/$REGION"
[ -d "$DIR" ] || { echo "No folder $DIR"; exit 2; }

fails=0
ok()   { echo "ok    $*"; }
warn() { echo "WARN  $*"; }
fail() { echo "FAIL  $*"; fails=$((fails + 1)); }

# First quoted or bare value of "key = value" in a file, without the comment.
val() { sed -nE "s/^ *$2 *= *\"?([^\"#]*[^\"# ])\"?.*/\1/p" "$1" | head -1; }

echo "== Files: $ENV"

# ECR is in the nonprod account, so its files are checked with nonprod.
if [ "$ENV" = nonprod ]; then
  paths=("$DIR" live/global bootstrap/terraform.tfvars)
else
  paths=("$DIR" bootstrap/live.tfvars)
fi
left=$(grep -rlE '^[^#]*(123456789012|999999999999)' "${paths[@]}" --include=*.tfvars --include=*.hcl || true)
if [ -n "$left" ]; then
  fail "placeholder account IDs (123456789012 / 999999999999) in:"
  while read -r f; do echo "        $f"; done <<<"$left"
else
  ok "no placeholder account IDs"
fi

EKS="$DIR/02-eks/terraform.tfvars"
if [ "$(val "$EKS" platform_admin_role_arns)" = "[]" ]; then
  fail "platform_admin_role_arns is empty in $EKS (plan refuses to run)"
else
  ok "platform admins set"
fi
if [ "$(val "$EKS" jenkins_agent_role_arns)" = "[]" ]; then
  warn "jenkins_agent_role_arns is empty: no Jenkins deployer role will be created"
fi
if [ "$(val "$EKS" endpoint_public_access)" = false ] && [ "$(val "$EKS" api_allowed_cidrs)" = "[]" ]; then
  if [ -d "$DIR/02a-access" ]; then
    warn "API is private: run 03-platform and 05-observability on the Jenkins agent (02a-access)"
  else
    warn "API is private and nothing here reaches it: add a 02a-access stack or api_allowed_cidrs"
  fi
fi
if [ "$(val "$DIR/03-platform/terraform.tfvars" route53_zone_id)" = null ]; then
  warn "route53_zone_id is null: add the certificate validation records to DNS by hand"
fi
[ -d modules/incident-assistant/lambda/build ] ||
  warn "Lambda package not built: run modules/incident-assistant/lambda/build.sh before 05-observability"

ACCESS="$DIR/02a-access/terraform.tfvars"
if [ -f "$ACCESS" ]; then
  warn "check that the Jenkins controller is at $(val "$ACCESS" jenkins_url)"
  kubectl_version=$(val "$ACCESS" kubectl)
  case "$kubectl_version" in
    "$(val "$EKS" kubernetes_version)".*) ok "kubectl $kubectl_version on the agent matches EKS" ;;
    *) fail "kubectl $kubectl_version on the agent does not match the EKS version" ;;
  esac
fi

version=$(val "$EKS" kubernetes_version)
tag=$(val "$DIR/03-platform/terraform.tfvars" cluster_autoscaler_image_tag)
case "$tag" in
  "v$version".*) ok "Cluster Autoscaler $tag matches EKS $version" ;;
  *) fail "Cluster Autoscaler $tag does not match EKS $version" ;;
esac

echo "== AWS: $REGION"
export AWS_PAGER="" AWS_DEFAULT_REGION=$REGION
if ! account=$(aws sts get-caller-identity --query Account --output text 2>/dev/null); then
  warn "no AWS credentials (or no AWS CLI): AWS checks skipped"
else
  bucket=$(val "$DIR/backend.hcl" bucket)
  case "$bucket" in
    *"$account"*) ok "signed in to account $account, same as backend.hcl" ;;
    *) fail "signed in to account $account, but backend.hcl uses $bucket" ;;
  esac

  status=$(aws eks describe-cluster-versions --cluster-versions "$version" --query 'clusterVersions[0].versionStatus' --output text 2>/dev/null)
  case "$status" in
    STANDARD_SUPPORT) ok "EKS $version is in standard support" ;;
    *) fail "EKS $version: ${status:-could not read the version status}" ;;
  esac

  type=$(sed -nE 's/.*instance_types *= *\["([^"]+)".*/\1/p' "$EKS" | head -1)
  for az in $(grep -E '^azs' "$DIR/01-network/terraform.tfvars" | grep -oE "${REGION}[a-z]"); do
    n=$(aws ec2 describe-instance-type-offerings --location-type availability-zone \
      --filters "Name=instance-type,Values=$type" "Name=location,Values=$az" \
      --query 'length(InstanceTypeOfferings)' --output text 2>/dev/null)
    if [ "$n" = 1 ]; then ok "$type offered in $az"; else fail "$type not offered in $az"; fi
  done

  # Node group at its maximum size must fit in the account's On-Demand vCPU quota.
  max=$(val "$EKS" max_size)
  vcpu=$(aws ec2 describe-instance-types --instance-types "$type" --query 'InstanceTypes[0].VCpuInfo.DefaultVCpus' --output text 2>/dev/null)
  quota=$(aws service-quotas get-service-quota --service-code ec2 --quota-code L-1216C47A --query Quota.Value --output text 2>/dev/null)
  if [[ "$vcpu" =~ ^[0-9]+$ && "$quota" =~ ^[0-9.]+$ ]]; then
    need=$((max * vcpu))
    if [ "${quota%.*}" -ge "$need" ]; then
      ok "On-Demand vCPU quota ${quota%.*} covers $max x $type ($need vCPU)"
    else
      fail "On-Demand vCPU quota ${quota%.*} is below $max x $type ($need vCPU): request an increase"
    fi
  else
    warn "could not read the On-Demand vCPU quota"
  fi

  # The incident assistant reserves 5 concurrent Lambda runs; AWS keeps 100 unreserved.
  lambda=$(aws lambda get-account-settings --query AccountLimit.UnreservedConcurrentExecutions --output text 2>/dev/null)
  if [[ "$lambda" =~ ^[0-9]+$ ]] && [ "$lambda" -lt 105 ]; then
    fail "unreserved Lambda concurrency is $lambda: 05-observability needs at least 105, request an increase"
  fi
fi

echo
if [ "$fails" -gt 0 ]; then echo "$fails thing(s) to fix before applying $ENV."; exit 1; fi
echo "Nothing blocking in $ENV. Read the WARN lines, then run bootstrap and the stacks in order."
