# DevOps project

[![CI](https://github.com/DenisALX26/devops-project/actions/workflows/ci.yml/badge.svg)](https://github.com/DenisALX26/devops-project/actions/workflows/ci.yml)

A small web page with everything a real one needs around it: a network, a server, automated
setup, a test pipeline, monitoring, containers, backups and security alerts.

I built it to learn DevOps. It runs on my laptop with [Floci](https://github.com/floci-io/floci),
a local AWS emulator, so it needs no AWS account and costs nothing.

## How it fits together

```mermaid
flowchart LR
    laptop["Laptop"]

    subgraph floci["Floci (local AWS)"]
        subgraph vpc["VPC 10.0.0.0/16"]
            subgraph public["Public subnet"]
                web["EC2 server: nginx, Prometheus, Grafana, Wazuh agent"]
                nat["NAT gateway"]
            end
            private["Private subnet"]
        end
        s3["S3 bucket, versioned"]
    end

    k8s["Kubernetes (kind): 2 copies of the site"]
    wazuh["Wazuh: alerts and dashboard"]

    laptop -->|"Terraform"| floci
    laptop -->|"Ansible over SSH"| web
    laptop -->|"Docker image"| k8s
    private --> nat
    web -->|"backup.sh"| s3
    web -->|"security events"| wazuh
```

| Part | Tool | Where |
|---|---|---|
| Network, server, firewall rules, S3 bucket | Terraform | `infra/` |
| Server setup | Ansible | `ansible/` |
| Web server and page | nginx | `nginx/`, `site/` |
| Monitoring | Prometheus, node exporter, Grafana | `grafana/`, `ansible/` |
| Container image | Docker | `Dockerfile` |
| Running the container | Kubernetes (kind) | `k8s/` |
| Backup | S3 and a Bash script | `scripts/backup.sh` |
| Security monitoring | Wazuh | agent in `ansible/` |
| Tests on every push | GitHub Actions | `.github/workflows/ci.yml` |

## Run it

You need Linux with Docker, Terraform, Ansible and the AWS CLI, plus an SSH key at
`~/.ssh/id_ed25519`. For the Kubernetes part, you also need `kind` and `kubectl`.

**1. Start Floci and create the infrastructure**

```bash
docker compose up -d
cp infra/terraform.tfvars.example infra/terraform.tfvars   # then fill in your values
terraform -chdir=infra init
terraform -chdir=infra apply
```

**2. Accept the server's SSH key**

A new server needs about 30 seconds before it accepts connections.

```bash
ip="$(terraform -chdir=infra output -raw instance_public_ip)"
ssh "root@$ip" exit
```

**3. Install and configure everything**

```bash
./scripts/deploy.sh
```

| What | Address |
|---|---|
| Site | `http://<ip>` |
| Grafana, with a ready-made dashboard | `http://<ip>:3000` |

You can run `deploy.sh` as often as you like. If nothing is different, it changes nothing.

## Back up and restore

`./scripts/backup.sh` saves the page that is live right now, not the copy in this repo. The bucket
keeps old versions, so backing up a broken page doesn't destroy the last good copy.

To restore an older version:

```bash
export AWS_ENDPOINT_URL=http://localhost:4566 AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test AWS_DEFAULT_REGION=us-east-1
ip="$(terraform -chdir=infra output -raw instance_public_ip)"
bucket="$(terraform -chdir=infra output -raw backup_bucket_name)"

aws s3api list-object-versions --bucket "$bucket" --prefix index.html \
  --query 'Versions[].[VersionId,Size,LastModified,IsLatest]' --output table
aws s3api get-object --bucket "$bucket" --key index.html --version-id <ID> /tmp/restored.html
scp /tmp/restored.html "root@$ip:/var/www/html/index.html"
```

## Run the site on Kubernetes

```bash
kind create cluster --name devops-project
docker build -t devops-project-site:1.1.0 .
kind load docker-image devops-project-site:1.1.0 --name devops-project
kubectl apply -f k8s/
kubectl rollout status deployment/site
kubectl port-forward service/site 8080:80
```

Then open `http://localhost:8080`. To release a new version, build and load the image with a new
tag, change the tag in `k8s/deployment.yml` and apply it again. The health checks keep the old
copies running until the new ones are ready.

## Security monitoring with Wazuh

Ansible installs the Wazuh agent on the server. The central part runs on the laptop, from the
[official Docker files](https://github.com/wazuh/wazuh-docker). It needs several GB of memory.

Clone it **outside this repo**, because it will contain private keys:

```bash
git clone -b v4.14.12 --depth 1 https://github.com/wazuh/wazuh-docker.git
cd wazuh-docker/single-node
mkdir -p config/wazuh_indexer_ssl_certs
chcon -R -t container_file_t config   # only on systems with SELinux, such as Fedora
```

By default, Wazuh opens all its ports to the network with publicly known passwords. This
`docker-compose.override.yml`, in the same folder, opens only the two agent ports and keeps the
dashboard on the laptop:

```yaml
services:
  wazuh.manager:
    ports: !override
      - "1514:1514"
      - "1515:1515"
  wazuh.indexer:
    ports: !reset []
  wazuh.dashboard:
    ports: !override
      - "127.0.0.1:443:5601"
```

```bash
docker compose -f generate-indexer-certs.yml run --rm generator
docker compose up -d
```

The dashboard is at `https://localhost`. The agent watches `/var/www/html`, so changing the page by
hand raises an alert that shows exactly what was changed.

## What the pipeline tests

Every push to `main` and every pull request runs three jobs:

- **terraform** checks the formatting and validates the code.
- **deploy-test** starts Floci, builds a new server from zero, runs `deploy.sh`, and checks that the
  live page is identical to the one in the repo.
- **docker** builds the image, runs it, and makes the same check.

## Limits

This is a learning project, not a production setup:

- **It has only run on Floci, not on real AWS.** There, you would need to remove the local endpoints
  and dummy credentials in `infra/providers.tf`, log in as `ubuntu` and let Ansible use `sudo`.
- **Grafana and Wazuh start with default passwords.** Change them before anyone else can reach them.
- **Floci doesn't enforce the firewall rules** for traffic from the laptop. That is why Grafana
  opens on port 3000, although only ports 22 and 80 are allowed.
- **Floci keeps its data inside its container.** Removing it deletes the server and the backups.

## Turn it off

This deletes the server and the backups:

```bash
docker rm -f $(docker ps -aq --filter name=floci-aws-ec2)
docker compose down
kind delete cluster --name devops-project
```

To stop Wazuh, run `docker compose down` in its folder.
