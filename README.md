# IT Ticket Management System

![CI/CD](https://github.com/pranav-p-97/ticket-management-system/actions/workflows/ci.yml/badge.svg)
![Python](https://img.shields.io/badge/Python-3.12-blue)
![AWS](https://img.shields.io/badge/Cloud-AWS-orange)
![Terraform](https://img.shields.io/badge/IaC-Terraform-purple)
![Docker](https://img.shields.io/badge/Containers-Docker-blue)

## Project Overview

An enterprise-style IT helpdesk REST API designed to demonstrate
end-to-end Cloud, DevOps, DevSecOps, and infrastructure automation.

The project covers the complete application lifecycle, from source
code management and automated testing to cloud provisioning,
continuous deployment, security scanning, monitoring, rollback,
database recovery, and infrastructure decommissioning.

## Key Features

- REST API for creating, viewing, updating, and deleting tickets
- PostgreSQL database with persistent Docker storage
- Automated database table initialization
- Docker-based application deployment
- Automated CI/CD using GitHub Actions
- Version-specific container images published to GHCR
- AWS infrastructure provisioning using Terraform
- Automated EC2 configuration using cloud-init
- GitHub-to-AWS authentication using OIDC
- Remote application deployment through AWS Systems Manager
- Automatic application rollback on deployment failure
- Container vulnerability scanning using Trivy
- Non-root application container execution
- Application health checks and resource monitoring
- Container log rotation
- PostgreSQL backup and recovery
- Cost-conscious AWS resource lifecycle management

## Technology Stack

| Category | Technology |
|---|---|
| Programming | Python 3.12 |
| Backend | FastAPI, Uvicorn |
| ORM | SQLAlchemy |
| Database | PostgreSQL 16 |
| API documentation | Swagger UI, OpenAPI |
| Containerization | Docker, Docker Compose |
| Version control | Git, GitHub |
| CI/CD | GitHub Actions |
| Container registry | GitHub Container Registry |
| Infrastructure as Code | Terraform |
| Cloud platform | AWS |
| AWS services | EC2, VPC, IAM, SSM, EBS |
| Authentication | GitHub OIDC, AWS STS |
| Security scanning | Trivy |
| Automated testing | Pytest |
| Automation | Bash |
| Operating systems | Ubuntu WSL2, Amazon Linux 2023 |

## Architecture

```mermaid
flowchart TD
    DEV["Developer - WSL2"] --> GIT["GitHub Repository"]
    GIT --> TEST["Automated Testing - Pytest"]
    TEST --> SCAN["Security Scanning - Trivy"]
    SCAN --> BUILD["Docker Build"]
    BUILD --> GHCR["GitHub Container Registry"]
    BUILD --> VALIDATE["Deployment and Rollback Validation"]
    VALIDATE --> OIDC["AWS Authentication - OIDC"]
    OIDC --> SSM["AWS Systems Manager"]

    TF["Terraform"] --> VPC

    subgraph VPC["AWS VPC"]
        subgraph SUBNET["Public Subnet"]
            subgraph EC2["EC2 - Amazon Linux 2023"]
                SSMAGENT["SSM Agent"]
                API["FastAPI Container"]
                DB["PostgreSQL Container"]
                VOL["Persistent Docker Volume"]
                OPS["Health Checks / Monitoring / Backup"]
                SSMAGENT --> API
                API --> DB
                DB --> VOL
                OPS --> API
                OPS --> DB
            end
        end
    end

    SSM --> SSMAGENT
    GHCR --> API
    USER["Administrator - SSH Tunnel"] --> API
```

The AWS infrastructure was deployed and tested successfully.
It has been decommissioned to avoid unnecessary cloud usage.

## CI/CD Pipeline

The GitHub Actions workflow contains five jobs:

| Job | Responsibility |
|---|---|
| test | Execute automated API tests |
| security-scan | Scan application container for vulnerabilities |
| build | Build and publish version-specific container images |
| deploy | Validate deployment and automatic rollback |
| aws-deploy | Deploy to AWS EC2 through OIDC and SSM |

Pull requests trigger testing, security scanning, and image build
validation.

Successful pushes to the main branch publish container images and
perform deployment validation. AWS deployment is conditional on
the AWS_DEPLOY_ENABLED repository variable.

Container images are tagged with the Git commit SHA and latest.

## API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| GET | / | Application health endpoint |
| GET | /tickets | List tickets |
| POST | /tickets | Create a ticket |
| GET | /tickets/{ticket_id} | Retrieve a ticket |
| PUT | /tickets/{ticket_id} | Update a ticket |
| DELETE | /tickets/{ticket_id} | Delete a ticket |
| GET | /docs | Interactive Swagger documentation |

## Local Deployment

### Prerequisites

- Git
- Docker Engine
- Docker Compose
- Linux or WSL2

Clone the repository:

```bash
git clone https://github.com/pranav-p-97/ticket-management-system.git
cd ticket-management-system
```

Configure environment variables:

```bash
cp .env.example .env
chmod 600 .env
```

Review the environment file and configure a strong, URL-safe
database password before starting the application.

Build and start the development environment:

```bash
docker compose up -d --build
```

Verify the application:

```bash
curl http://localhost:8000/
curl http://localhost:8000/tickets
```

Swagger UI:

http://localhost:8000/docs

## Container Registry Deployment

Deploy a published container image:

```bash
IMAGE_TAG=latest ./scripts/deploy.sh
```

Deploy a specific published commit:

```bash
IMAGE_TAG=<published-commit-sha> ./scripts/deploy-with-rollback.sh
```

The production-style Compose configuration uses a published
application image instead of building it locally.

Do not run the development and production-style Compose
configurations simultaneously because they share container names
and database storage.

## AWS Infrastructure

Terraform provisions the following infrastructure:

- Custom VPC and public subnet
- Internet gateway and route table
- Security group with restricted SSH access
- EC2 instance running Amazon Linux 2023
- Encrypted gp3 EBS root volume
- EC2 SSH key pair
- IAM instance role and instance profile
- GitHub OIDC identity provider
- IAM deployment role and deployment permissions

The EC2 bootstrap script automatically configures Docker,
Docker Compose, Git, swap memory, AWS Systems Manager,
and application environment variables.

The tested deployment used a t3.micro instance in ap-southeast-2.

See [AWS deployment guide](docs/aws-deployment.md).

## Security Implementation

- Application container runs as a non-root user
- SSH access restricted to a trusted IPv4 address
- API bound to the host loopback interface
- Database port not published in production-style Compose
- IMDSv2 required on EC2
- Encrypted EBS storage
- Environment files excluded from Git
- Temporary AWS credentials obtained through OIDC
- Deployment role restricted to the designated EC2 instance
  for SSM SendCommand
- GitHub Actions pinned to commit SHAs
- Trivy scanning blocks fixable HIGH and CRITICAL findings

During security validation, Trivy detected seven HIGH-severity
OS package findings. The affected Debian packages were upgraded,
the security scan passed, and the patched application was
successfully deployed to AWS.

## Operational Automation

| Script | Purpose |
|---|---|
| scripts/deploy.sh | Application deployment |
| scripts/deploy-with-rollback.sh | Deployment with automatic rollback |
| scripts/aws-deploy.sh | AWS deployment orchestration |
| scripts/healthcheck.sh | HTTP availability verification |
| scripts/monitor.sh | Container and system health monitoring |
| scripts/backup.sh | PostgreSQL logical backup |
| scripts/cleanup.sh | Stop application containers |

## Monitoring and Logging

Monitoring includes:

- Docker service availability
- Container running and health status
- Container restart counts
- API and database connectivity
- Container CPU and memory utilization
- Host disk utilization
- Host memory utilization

Configured thresholds:

- Disk utilization: 80%
- Memory utilization: 85%

Docker logs use the json-file driver with a maximum size of
10 MB per file and a maximum of three files per container.

Run monitoring:

```bash
./scripts/monitor.sh
```

Inspect application logs:

```bash
docker logs --tail 50 ticket-api
docker logs --tail 50 ticket-db
```

## Backup and Recovery

Create a PostgreSQL backup:

```bash
./scripts/backup.sh
```

Backups are stored locally in the ignored backups directory.

Recovery was validated using a separate temporary PostgreSQL
database, including restoration of a backup downloaded from AWS
after the original cloud infrastructure was decommissioned.

## Automatic Rollback

The rollback script records the previous working application
image before deploying a new version.

If deployment fails, the script attempts to restore the previous
working image and verifies application availability.

Rollback was tested using an intentionally faulty container image
in local, CI, and AWS environments.

The AWS rollback test restored the previous application image
while preserving the existing database container and records.

## Validation Results

| Test | Result |
|---|---|
| Automated API testing | Passed |
| Container build and publishing | Passed |
| Trivy security gate | Passed |
| Automated AWS deployment | Passed |
| OIDC authentication | Passed |
| SSM remote deployment | Passed |
| Database persistence | Passed |
| Automatic rollback | Passed |
| Non-root container execution | Passed |
| AWS monitoring | Passed - zero alerts |
| AWS database backup restoration | Passed |
| Terraform infrastructure destruction | Passed |

[Successful end-to-end AWS workflow](https://github.com/pranav-p-97/ticket-management-system/actions/runs/47812754015)

## Cost Management

The infrastructure was designed as a small, temporary learning
environment.

Cost-conscious decisions included:

- Small EC2 instance
- Standard CPU credit mode
- Minimal encrypted EBS storage
- No NAT gateway
- No managed load balancer
- No managed database service
- Infrastructure destruction after validation

All 16 Terraform-managed AWS resources were destroyed after
testing. AWS CLI checks confirmed no remaining active EC2
instances, EBS volumes, Elastic IPs, snapshots, NAT gateways,
or load balancers in the tested region.

AWS automatic deployment is currently disabled.

## Project Structure

```text
ticket-management-system/
├── .github/workflows/
│   └── ci.yml
├── backend/
│   ├── Dockerfile
│   ├── main.py
│   ├── database.py
│   ├── db_models.py
│   ├── models.py
│   ├── requirements.txt
│   └── test_main.py
├── infrastructure/
│   └── terraform/
├── scripts/
├── docs/
├── .env.example
├── docker-compose.yml
├── docker-compose.prod.yml
└── README.md
```

## Current Limitations and Future Improvements

This is a production-style learning project, not a fully
production-ready enterprise service.

Potential improvements include:

- React frontend
- Azure deployment
- API authentication and authorization
- HTTPS and domain configuration
- High availability and load balancing
- Kubernetes deployment
- Terraform remote state management
- Database schema migrations
- PostgreSQL integration tests in CI
- Centralized monitoring and alerting
- Scheduled encrypted off-site backups
- Image digest pinning and artifact signing
- Scanning the exact published image digest

The current security gate excludes vulnerabilities without
available fixes. Monitoring is on-demand and post-deployment,
rather than a continuous alerting platform. Application rollback
does not include database schema rollback.

## Author

Pranav P

IT Application Engineer transitioning into Cloud Engineering
and DevOps.

This project demonstrates practical skills in Linux, AWS,
Terraform, Docker, CI/CD, infrastructure automation, application
deployment, security, troubleshooting, and operational recovery.
