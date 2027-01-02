#!/usr/bin/env bash
# =============================================================================
# File   : scripts/kube-tunnel.sh
# Purpose: kubectl from a laptop to the private cluster, through the access host (02a-access).
#          Keep it running, and use kubectl in a second terminal with the KUBECONFIG it prints.
#
#   scripts/kube-tunnel.sh nonprod [local-port]      (or: make tunnel ENV=nonprod)
#
# Needs: AWS CLI v2, the Session Manager plugin, kubectl, and aws sso login with a role listed
# in platform_admin_role_arns or developer_role_arns (02-eks) that may also use SSM
# (ssm:StartSession on the access host).
# =============================================================================
set -euo pipefail

ENV="${1:-nonprod}"
PORT="${2:-8443}"
REGION=me-central-1
NAME="nextgen-$ENV-mec1"
CLUSTER="$NAME-eks"
KUBECONFIG_FILE="$HOME/.kube/nextgen-$ENV" # separate file: your normal kubeconfig is not touched

for tool in aws kubectl session-manager-plugin; do
  command -v "$tool" >/dev/null || { echo "Install $tool first."; exit 1; }
done

endpoint=$(aws eks describe-cluster --region "$REGION" --name "$CLUSTER" --query cluster.endpoint --output text)
host="${endpoint#https://}"

instance=$(aws ec2 describe-instances --region "$REGION" \
  --filters "Name=tag:Name,Values=$NAME-access-host" "Name=instance-state-name,Values=running" \
  --query 'Reservations[0].Instances[0].InstanceId' --output text)
if [ "$instance" = None ]; then
  echo "No running access host named $NAME-access-host. Apply 02a-access, or start the instance."
  exit 1
fi

# kubectl talks to localhost, but still checks the certificate against the real endpoint name.
mkdir -p "$(dirname "$KUBECONFIG_FILE")"
aws eks update-kubeconfig --region "$REGION" --name "$CLUSTER" --alias "$CLUSTER" --kubeconfig "$KUBECONFIG_FILE" >/dev/null
entry=$(kubectl --kubeconfig "$KUBECONFIG_FILE" config view -o jsonpath="{.contexts[?(@.name=='$CLUSTER')].context.cluster}")
kubectl --kubeconfig "$KUBECONFIG_FILE" config set-cluster "$entry" \
  --server="https://localhost:$PORT" --tls-server-name="$host" >/dev/null

echo "Tunnel to $CLUSTER on localhost:$PORT. Press Ctrl+C to close it. In another terminal:"
echo "  export KUBECONFIG=$KUBECONFIG_FILE"
echo "  kubectl get nodes"
exec aws ssm start-session --region "$REGION" --target "$instance" \
  --document-name AWS-StartPortForwardingSessionToRemoteHost \
  --parameters "host=$host,portNumber=443,localPortNumber=$PORT"
