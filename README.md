# NextGen-Terraform-ME

Infrastructure as code for the NextGen (tetsh) platform in the **Middle East**: one AWS
Region, me-central-1 (UAE), and one Amazon EKS cluster per environment. It also builds the
network, container registry, databases, shared storage, add-ons and monitoring they need.

| Environment | Cluster | AWS account | VPC | Nodes (m6i.2xlarge) | Namespaces |
| --- | --- | --- | --- | --- | --- |
| Nonprod | `nextgen-nonprod-mec1-eks` | nonprod | `10.20.0.0/16` | 8 to 18 | `dev`, `qa-uae`, `qa-ksa`, `qa-leb`, `qa-egy`, `uat-uae`, `uat-ksa`, `uat-leb`, `uat-egy` |
| Pre-prod | `nextgen-preprod-mec1-eks` | live | `10.30.0.0/16` | 15 to 30 | `preprod-uae`, `preprod-ksa`, `preprod-leb`, `preprod-egy` |
| Prod | `nextgen-prod-mec1-eks` | live | `10.40.0.0/16` | 15 to 30 | `prod-uae`, `prod-ksa`, `prod-leb`, `prod-egy` |

Node counts and database sizes are planning figures.

This repo replaces `live/nonprod/me-central-1` of the older `NextGen-Terraform` repo. Both use
the same resource names and state keys, so **apply the UAE stacks from this repo only**.

## What differs between environments

| Setting | Nonprod | Pre-prod | Prod |
| --- | --- | --- | --- |
| NAT gateways | 1 | 1 per AZ | 1 per AZ |
| RDS | dev, qa, uat (single-AZ) | 1 Multi-AZ, db.m7g.large | 1 Multi-AZ, db.m7g.xlarge |
| RDS backups | 3 days (dev), 7 days (qa, uat) | 14 days | 35 days |
| EKS control-plane logs | 30 days | 90 days | 365 days |
| Jenkins deployer role | push images and deploy | deploy only | deploy only |

## What gets built

| Stack | Creates |
| --- | --- |
| `bootstrap` | S3 state bucket (versioned, encrypted, TLS-only, S3-native locking) and the `nextgen-terraform` IAM role, once per account; the `jenkins-agent` role in the nonprod account |
| `live/global/me-central-1/ecr` | 25 ECR repositories in the nonprod account, one per application module; the live account may pull from them |
| `live/<env>/me-central-1/01-network` | VPC, 3 public / 3 private / 3 database subnets, NAT, flow logs, VPC endpoints |
| `live/<env>/me-central-1/02-eks` | EKS cluster (private API, KMS-encrypted secrets), Linux managed node group, core add-ons, access entries, Jenkins deployer role |
| `live/nonprod/me-central-1/02a-access` | Access host for kubectl through an SSM tunnel, and the Jenkins agent that runs the Terraform jobs. Nonprod only so far |
| `live/<env>/me-central-1/03-platform` | AWS Load Balancer Controller, Cluster Autoscaler, External Secrets Operator, metrics-server, the application namespaces, the `aws-secrets-manager` ClusterSecretStore, ACM certificate |
| `live/<env>/me-central-1/04-data` | RDS, and EFS with one access point per namespace for fileservice |
| `live/<env>/me-central-1/05-observability` | Prometheus, Alertmanager and Grafana; the EKS incident assistant: SNS topic, Lambda in the VPC, read-only EKS access, Bedrock and SES email |

`<env>` is `nonprod`, `preprod` or `prod`. `03-platform` also creates the
application namespaces, because the Jenkins deployer role may only work inside them.

## Naming convention

Every resource is named `<company>-<environment>-<region_code>-<component>[-<qualifier>]`.

| Part | Values |
| --- | --- |
| company | `nextgen` |
| environment | `nonprod`, `preprod`, `prod`, `global` |
| region_code | `mec1` = me-central-1 (UAE) |
| component | `vpc`, `snet-private-1a`, `nat-1`, `eks`, `ng-general`, `rds-qa`, `efs`, `role-...`, `irsa-...`, `kms-...` |

Examples:

| Resource | Name |
| --- | --- |
| VPC | `nextgen-nonprod-mec1-vpc` |
| Private subnet in AZ a | `nextgen-nonprod-mec1-snet-private-1a` |
| EKS cluster | `nextgen-nonprod-mec1-eks` |
| Node group | `nextgen-nonprod-mec1-ng-general` |
| Node IAM role | `nextgen-nonprod-mec1-role-eks-node` |
| IRSA role for External Secrets | `nextgen-nonprod-mec1-irsa-external-secrets` |
| QA database | `nextgen-nonprod-mec1-rds-qa` |
| Jenkins deploy role | `nextgen-nonprod-mec1-role-jenkins-deployer` |
| ECR repository | `nextgen/com.tetsh.payer` |
| State bucket | `nextgen-tfstate-<account-id>-mec1` |
| Secrets Manager path | `nextgen/<env>/<bu-namespace>/<module>` |

Every resource also carries these tags: `Company=NextGen`, `Environment`, `Project=tetsh-platform`,
`Owner`, `ManagedBy=terraform`, `Repository=NextGen-Terraform-ME`.

## Layout

```
bootstrap/                      state bucket and Terraform role (local state, once per account)
modules/                        reusable building blocks, no provider config
  vpc/  eks/  irsa-role/  ecr/  rds/  efs/  acm/  platform-addons/
  private-host/  monitoring/  incident-assistant/ (incl. lambda/ code and build.sh)
live/
  global/me-central-1/ecr/      shared ECR
  nonprod/me-central-1/         dev, QA, UAT        (nonprod account)
  preprod/me-central-1/         sign-off            (live account)
  prod/me-central-1/            end users           (live account)
    backend.hcl                 state bucket settings, one per environment
    01-network/  02-eks/  03-platform/  04-data/  05-observability/
    02a-access/                 access host and Jenkins agent (nonprod only)
Jenkinsfile                     fmt, validate, tflint, plan, approval, apply
Makefile                        same steps for a laptop
scripts/preflight.sh            lists what is missing before an environment can be applied
scripts/kube-tunnel.sh          kubectl from a laptop to the private cluster
```

Inside every stack and module folder, each kind of block has its own file:

| File | Holds |
| --- | --- |
| `main.tf` (plus `nodes.tf`, `addons.tf`, `iam.tf` where a folder is large) | resources and module calls |
| `data.tf` | every `data` block: lookups, IAM policy documents, other stacks' state |
| `locals.tf` | every `locals` block: names, tags, computed values |
| `variables.tf`, `variables-common.tf` | inputs |
| `outputs.tf` | outputs |
| `providers.tf`, `versions.tf` | provider settings, versions, state backend (stacks only) |

Each stack has its own state file, so a mistake in one stack cannot damage another.
Later stacks read earlier ones through `terraform_remote_state`.

## Before the first apply

Fill in these values. Every one is marked in the `terraform.tfvars` files.
`make preflight ENV=nonprod` lists what is still missing. Signed in to AWS, it also checks the
account, EKS version, instance types and quotas. It changes nothing.

1. **AWS account IDs** in `live/*/me-central-1/backend.hcl` and in `state_bucket` in each tfvars. Placeholders: `123456789012` = nonprod account, `999999999999` = live account (also in `pull_account_ids` of the ECR stack).
   The same account ID is in the `nextgen-terraform` role ARN: `assume_role` in `backend.hcl` and `terraform_role_arn` in each tfvars.
   In `bootstrap/terraform.tfvars` and `bootstrap/live.tfvars`, set `terraform_runner_arns` to the DevOps SSO role. The live account also lists the nonprod `jenkins-agent` role, which bootstrap creates.
2. **VPC CIDRs** `10.20.0.0/16`, `10.30.0.0/16` and `10.40.0.0/16` in `01-network`: confirm they do not overlap other VPCs, the VPN or on-premises ranges.
3. **Access** in `02-eks`:
   - `platform_admin_role_arns`: at least one role. Terraform refuses to plan without it, because the cluster creator gets no automatic admin.
   - `jenkins_agent_role_arns`: output `jenkins_agent_role_arn` of `bootstrap`.
   - `api_allowed_cidrs`: other networks that reach the private API endpoint, such as an office VPN. `02a-access` adds its own two machines.
   - `jenkins_url` in `02a-access`: a Jenkins controller that already runs and answers on HTTPS port 443.
4. **EKS version** `1.36` (standard support ends 2 Aug 2027): confirm with `aws eks describe-cluster-versions --region me-central-1`, and keep `cluster_autoscaler_image_tag` in `03-platform` on the same minor version.
5. **Database engine** in `04-data`: PostgreSQL 17 is an assumption. Set the engine the application uses today.
6. **Certificate** in `03-platform`: `*.tt.cloud`. Set `route53_zone_id` if the zone is in Route 53. If it isn't, add the validation records from the `certificate_validation_records` output to DNS.
7. **Instance types**: m6i.2xlarge nodes and db.t4g / db.m7g databases. Confirm they are offered in me-central-1 for your account.

## Who Terraform runs as

No access keys are stored anywhere. Terraform always runs as one IAM role per account,
`nextgen-terraform`, created by `bootstrap/iam.tf`:

| Identity | Where it comes from | What it does |
|---|---|---|
| `jenkins-agent` | `bootstrap/jenkins.tf`; the agent's EC2 instance profile | assumes `nextgen-terraform` and the deployer roles, and reads its own Jenkins secret. Terraform can use this role but not change it |
| DevOps SSO role | `aws sso login` on a laptop | runs `bootstrap`, and may assume `nextgen-terraform` |
| `nextgen-terraform` | `bootstrap/iam.tf` | creates everything under `live/`: PowerUserAccess plus IAM limited to `nextgen-*` roles and policies and the EKS OIDC provider; cluster admin in EKS |

Every stack assumes it in three places: `providers.tf` (the AWS provider, and the Helm
provider's token in 03-platform), `backend.hcl` (state) and `data.tf` (other stacks' state).
Its ARN goes in `terraform_role_arn` in each stack's `terraform.tfvars`.

`bootstrap` itself runs with the admin's own SSO credentials, because it creates the role.

## Apply order

Requirements: Terraform >= 1.10, AWS CLI v2, SSO credentials for each account (bootstrap), then the `nextgen-terraform` role for every stack.

Bootstrap the nonprod account, signed in to it:

```bash
cd bootstrap
terraform init
terraform apply
```

Bootstrap the live account, signed in to **that** account, in its own workspace:

```bash
terraform workspace new live
terraform apply -var-file=live.tfvars
```

Then the shared registry:

```bash
make plan  STACK=live/global/me-central-1/ecr
make apply STACK=live/global/me-central-1/ecr
```

Then run the same `make plan` / `make apply` for each stack in this order, for nonprod first,
then `live/preprod/...`, then `live/prod/...`:

1. `live/nonprod/me-central-1/01-network`
2. `live/nonprod/me-central-1/02-eks`
3. `live/nonprod/me-central-1/02a-access` (nonprod only, always from a laptop: see [Access to the private cluster](#access-to-the-private-cluster-02a-access))
4. `live/nonprod/me-central-1/03-platform` (on the Jenkins agent: it needs the private API)
5. `live/nonprod/me-central-1/04-data`
6. `live/nonprod/me-central-1/05-observability` (on the Jenkins agent; build the Lambda first: see [Monitoring and the incident assistant](#monitoring-and-the-incident-assistant-05-observability))

Steps 1 to 3 run from a laptop, because the agent does not exist until step 3.

## Access to the private cluster (02a-access)

The Kubernetes API has no public address. Two machines in the private subnets can reach it. Neither
has a public IP, an SSH key or an open inbound port.

```
you      -> SSM Session Manager -> access host -> private Kubernetes API
Jenkins controller <- HTTPS <- Jenkins agent   -> private Kubernetes API, and AWS as nextgen-terraform
```

**kubectl from a laptop.** Needs the AWS CLI, the Session Manager plugin and kubectl, signed in
with a role listed in `platform_admin_role_arns` or `developer_role_arns`:

```bash
make tunnel ENV=nonprod
```

Leave it running and follow the two commands it prints. The tunnel only carries traffic: what you
may do in the cluster depends on your own role, not on the access host.

**Connecting the Jenkins agent**, once, after applying the stack:

1. In Jenkins, create a permanent agent named `nonprod-mec1-terraform` with the label `terraform`,
   the remote root directory `/var/lib/jenkins` and the launch method "by connecting it to the controller".
2. Store the secret Jenkins shows, in bash, with the command from
   `terraform output -raw jenkins_agent_secret_command`. The agent retries every 30 seconds and
   connects by itself.

No Jenkins controller yet? Open a shell on the agent, clone this repo and use the same `make`
commands there:

```bash
aws ssm start-session --region me-central-1 --target <jenkins_agent_id output>
```

Good to know:

- Any job on this agent can become `nextgen-terraform`. Keep the `terraform` label for this repo's
  pipeline and limit who can edit its jobs. Give application pipelines their own agent and role.
- `02a-access` is not in the Jenkinsfile: a job there could replace the machine it runs on.
- Changing a tool version or `jenkins_url` replaces the agent. It reconnects by itself.

### Before pre-prod and prod

- The Jenkins agent runs in the nonprod account. Its role may already assume the live account's
  `nextgen-terraform` role (`jenkins_target_account_ids`), but it still needs a network path (Transit Gateway, VPC peering or VPN)
  to the private API of both live clusters, listed in `api_allowed_cidrs`.
- Set `jenkins_agent_role_arns` in both `02-eks` stacks, and add an access host (`modules/private-host`).
- Add a permissions boundary to the Terraform role (see `bootstrap/data.tf`).
- Test every change in nonprod, then pre-prod, before prod. All three use the modules on the
  same branch, so a module change shows up in the next plan of each environment.

Commit the `.terraform.lock.hcl` file that `terraform init` creates in each stack, after
adding hashes for every platform your team uses:

```bash
terraform providers lock -platform=linux_amd64 -platform=darwin_arm64 -platform=windows_amd64
```

## Monitoring and the incident assistant (05-observability)

```
Prometheus rule fires (KubePodCrashLooping, KubePodNotReady, KubeContainerWaiting,
KubeDeploymentReplicasMismatch, KubeJobFailed) in an app namespace
  -> Alertmanager: groups by pod, at most one message per pod every 4 hours
  -> SNS topic <name>-pod-alerts (Alertmanager signs with its IRSA role, no keys)
  -> Lambda <name>-incident-assistant, in the private subnets
       reads pod status, events, last 80 log lines (and the logs before the last
       restart) through a read-only EKS access entry (no Secrets)
       redacts passwords, tokens, keys and email addresses
       asks Claude on Amazon Bedrock for likely causes and fixes
  -> SES email to the team: the analysis, then the raw facts it was based on
```

If Bedrock fails or declines, the email still goes out with the raw facts.
Lambda concurrency is capped at 5 so an alert storm can't run up the Bedrock bill.

Before the first apply of this stack:

1. Build the Lambda package: `modules/incident-assistant/lambda/build.sh` (Jenkins does this in the "Build Lambda" stage).
2. In the Bedrock console, enable access to the models in `terraform.tfvars` and confirm they can be called from `bedrock_region`. Claude Opus 5.6 needs the account's data retention set to 30 days.
3. Model IDs starting with `global.` may process requests outside the UAE. Get security sign-off before sending pre-prod or prod log extracts, or use an in-Region model.
4. Use a different sender for each environment: pre-prod and prod share an account, and an SES identity can exist only once. Set `alert_sender_email` and `alert_recipient_emails`. SES emails the sender a verification link on the first apply; while SES is in sandbox mode, verify each recipient too.

Grafana admin password: `terraform output -raw grafana_admin_password_command` prints the command that reads it.

## Design decisions

- **Linux nodes only.** All 25 modules are .NET 8, Java, Python or a front end, and all run in Linux containers.
- **Private API endpoint.** The Kubernetes API is reachable only from inside the VPC: people go through the access host, pipelines through the Jenkins agent, and other networks only if listed in `api_allowed_cidrs`.
- **No static AWS keys.** Terraform runs as the `nextgen-terraform` role, assumed by the Jenkins agent role. Pods use IRSA roles. The application pipeline assumes a separate deployer role that deploys only into each cluster's application namespaces; only the nonprod one can push images.
- **Prefix delegation.** The VPC CNI hands out IP prefixes, so 110 pods fit per node; private subnets are /19 to leave room.
- **Cluster Autoscaler owns node count.** Terraform ignores `desired_size` after the first apply.
- **Single NAT gateway** in nonprod to save cost; one per AZ in pre-prod and prod.
- **Databases outside the cluster.** RDS generates the master password and keeps it in Secrets Manager; nothing secret is in this repository.
- **Immutable image tags.** A release tag such as `1370.1` can never be overwritten, so the same image moves from dev to QA, UAT, pre-prod and prod.
