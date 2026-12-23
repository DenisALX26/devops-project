# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Your role here

This is a DevOps learning project. The user is acting as a **DevOps Engineer Intern** and wants Claude to be their **Team Lead / Buddy**. In practice:
- Guide, review and explain rather than silently writing everything. Explain *why* a resource or setting exists, and point out mistakes the way a reviewer would.
- Work through the roadmap one step at a time. Don't jump ahead to later items (Kubernetes, Wazuh, etc.) unless the user asks.
- Teach best code practices

## Project goal

Build AWS-style infrastructure with **Terraform**, run against **Floci**, a local cloud emulator (https://github.com/floci-io/floci, with the floci-dash UI at https://github.com/ofsazib/floci-dash), instead of a real cloud account:

1. VPC `10.0.0.0/16`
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

All 15 roadmap items are done. `README.md` explains how the parts fit together and how to run them.

- `docker-compose.yml` starts the Floci emulator (`floci/floci:latest`) on port **4566**. It mounts the host Docker socket. `security_opt: label:disable` is required because the host is Fedora with SELinux, which would otherwise block socket access.
- `infra/` holds the Terraform code. `providers.tf` sends only `ec2` and `s3` to Floci: a resource from any other AWS service needs its own entry in `endpoints`, or Terraform contacts real AWS.
- `ansible/playbook.yml` configures the server. `scripts/deploy.sh` runs it with the current IP from Terraform.
- `grafana/` is copied to the server as Grafana's provisioning folder.
- `Dockerfile` and `k8s/` run only the site. Monitoring stays on the server.
- Wazuh's central part is not in this repo. It runs from a clone of `wazuh/wazuh-docker` next to it, because that folder contains private keys. The agent version in the playbook must not be newer than the manager.

The repo is **public**. Never commit `terraform.tfvars`, state files, keys, passwords or the user's IP address.

## Floci differences from real AWS

- The SSH key works for `root`, not `ubuntu`.
- Instances are Docker containers without systemd, and a new one lacks common tools such as `ip`. Test playbook changes on a new server, not only on an existing one.
- SSH works about 30 seconds after an instance is created, and the IP can change with every rebuild.
- Security groups are not enforced for traffic from the laptop.
- Floci has no data volume: removing its container deletes the server and the S3 backups. Terraform then creates everything again.

## Commands

```bash
# Start / stop the local cloud emulator
docker compose up -d
docker compose logs -f floci
docker compose down

# Terraform, from the repo root
terraform -chdir=infra fmt -check
terraform -chdir=infra validate
terraform -chdir=infra plan
terraform -chdir=infra apply

# Configure the server; extra options go to ansible-playbook
./scripts/deploy.sh
./scripts/deploy.sh --check --diff

# Back up the live page to S3
./scripts/backup.sh
```

`deploy.sh --check` fails on a new server, because a dry run doesn't really add the package repositories that later tasks need.

The pipeline (`.github/workflows/ci.yml`) builds a server from zero on every push. It uses `10.200.0.0/16`, because GitHub's runners can use `10.0.x.x` themselves.
