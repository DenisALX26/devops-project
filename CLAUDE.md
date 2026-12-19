# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Your role here

This is a DevOps learning project. The user is acting as a **DevOps Engineer Intern** and wants Claude to be their **Team Lead / Buddy** (see `ides.txt`). In practice:
- Guide, review and explain rather than silently writing everything. Explain *why* a resource or setting exists, and point out mistakes the way a reviewer would.
- Work through the roadmap one step at a time. Don't jump ahead to later items (Kubernetes, Wazuh, etc.) unless the user asks.
- Teach best code practices

## Project goal (roadmap from `ides.txt`)

Build AWS-style infrastructure with **Terraform**, run against **Floci**, a local cloud emulator (https://github.com/floci-io/floci, with the floci-dash UI at https://github.com/ofsazib/floci-dash), instead of a real cloud account:

1. VPC `10.0.0.0/16` (written "vcn" in `ides.txt`)
2. Subnets: public `10.0.0.0/24`, private `10.0.1.0/24`
3. Internet gateway, a route table linked to the IGW and the public subnet, and a security group
4. EC2 `t2.micro` Ubuntu in the public subnet, reached over SSH (port 22) with a key pair
5. NAT gateway (optional)
6–8. Install nginx on the EC2 instance and serve a static `.html` site
9. Security group ingress rule for port 80
10. GitHub Actions workflow that runs `terraform apply`
11. Grafana + Prometheus + node exporter
12. Dockerize the app
13. Deploy the container to Kubernetes
14. Wazuh for security monitoring
15. Back up the HTML file to an S3 bucket

## Layout and current state

- `docker-compose.yml` starts the Floci emulator (`floci/floci:latest`) on port **4566**. It mounts the host Docker socket. `security_opt: label:disable` is required because the host is Fedora with SELinux, which would otherwise block socket access.
- `infra/` holds the Terraform code. `infra/main.tf` is currently empty: no provider, backend or resources exist yet.
- The git repo has no commits yet.

When the Terraform AWS provider is added, it must point at the Floci endpoint (`http://localhost:4566`) rather than real AWS. Check the Floci README for the required provider settings, such as endpoint overrides, dummy credentials and skipping validation; don't guess them.

## Commands

```bash
# Start / stop the local cloud emulator
docker compose up -d
docker compose logs -f floci
docker compose down

# Terraform (run inside infra/)
cd infra
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
terraform destroy
```
