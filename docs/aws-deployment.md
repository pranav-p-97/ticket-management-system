# AWS Infrastructure and Deployment Guide

## Prerequisites

- AWS account
- AWS CLI with authenticated credentials
- Terraform
- GitHub CLI
- SSH key pair
- Permission to create EC2, VPC and IAM resources

Review AWS pricing and available credits before provisioning.

## 1. Prepare Terraform

```bash
cd infrastructure/terraform
cp terraform.tfvars.example terraform.tfvars
```

Review terraform.tfvars and configure the trusted SSH CIDR,
public key path, AWS region, and instance type.

Authenticate to AWS using an authorized profile.

```bash
aws sts get-caller-identity
terraform init
terraform fmt -check
terraform validate
terraform plan -out=deployment.tfplan
```

Review the complete plan before applying it.

```bash
terraform apply deployment.tfplan
terraform output
```

## 2. Verify EC2 Bootstrap

Connect using the SSH command provided by Terraform.

```bash
sudo cloud-init status --wait
sudo systemctl status docker
sudo systemctl status amazon-ssm-agent
docker --version
docker compose version
free -h
```

Verify the application directory and bootstrap completion marker.

## 3. Configure GitHub Deployment

From the Terraform directory:

```bash
gh variable set AWS_DEPLOY_ENABLED --body false
gh variable set AWS_REGION --body "$(terraform output -raw aws_region)"
gh variable set AWS_INSTANCE_ID --body "$(terraform output -raw instance_id)"
gh variable set AWS_ROLE_ARN --body "$(terraform output -raw github_deploy_role_arn)"
```

The IAM OIDC trust policy is configured for the original GitHub
repository and its main branch.

When deploying from a different repository, update the trust
policy to match that repository's actual OIDC subject format.

Verify that the EC2 instance is registered and online in SSM
before enabling deployment.

```bash
aws ssm describe-instance-information
```

Enable AWS deployment only when infrastructure is ready.

```bash
gh variable set AWS_DEPLOY_ENABLED --body true
```

A successful push to main triggers the deployment workflow.

## 4. Verify Application

Connect to EC2 and execute:

```bash
sudo -i
cd /opt/ticket-management-system
docker compose -f docker-compose.prod.yml ps
./scripts/healthcheck.sh
./scripts/monitor.sh
curl -fsS http://localhost:8000/tickets
```

The API is intentionally restricted to the host loopback
interface. Use the Terraform-provided SSH tunnel command for
remote browser access.

## 5. Backup

```bash
./scripts/backup.sh
```

Transfer the backup securely to a local machine before
destroying infrastructure.

Verify file integrity and test restoration in a separate
database.

## 6. Decommission Infrastructure

Disable AWS deployment and confirm no deployment is running.

```bash
gh variable set AWS_DEPLOY_ENABLED --body false
gh run list --status in_progress
gh run list --status queued
```

From the Terraform directory:

```bash
terraform plan -destroy -out=destroy.tfplan
```

Review the destruction plan and verify backups before applying.

```bash
terraform apply destroy.tfplan
terraform state list
```

Check AWS for remaining compute, storage, networking and
load-balancing resources. Review billing separately because
usage and cost reporting may be delayed.

## Deployment Status

The original AWS environment was successfully deployed,
tested, backed up, and decommissioned.

Recreating the environment requires new Terraform outputs and
updated GitHub deployment variables.

The Terraform state is stored locally. Preserve and protect it
while infrastructure exists.
