#!/usr/bin/env bash
# Configure the web server with Ansible, using the current IP from Terraform.
#
# Usage: ./scripts/deploy.sh [extra ansible-playbook options]
#   ./scripts/deploy.sh
#   ./scripts/deploy.sh --check --diff
set -euo pipefail

# Go to the repo root, so the script works from any folder.
cd "$(dirname "${BASH_SOURCE[0]}")/.."

server_ip="$(terraform -chdir=infra output -raw instance_public_ip)"
echo "Deploying to ${server_ip}"

ansible-playbook -i ansible/inventory.ini ansible/playbook.yml \
  -e "ansible_host=${server_ip}" "$@"
