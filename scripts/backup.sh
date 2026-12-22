#!/usr/bin/env bash
# Save the live page to the S3 backup bucket.

set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Floci by default; its credentials are dummy values
export AWS_ENDPOINT_URL="${AWS_ENDPOINT_URL:-http://localhost:4566}"
export AWS_ACCESS_KEY_ID="${AWS_ACCESS_KEY_ID:-test}"
export AWS_SECRET_ACCESS_KEY="${AWS_SECRET_ACCESS_KEY:-test}"
export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}"

server_ip="$(terraform -chdir=infra output -raw instance_public_ip)"
bucket="$(terraform -chdir=infra output -raw backup_bucket_name)"

page="$(mktemp)"
trap 'rm -f "$page"' EXIT

curl -fsS --max-time 10 -o "$page" "http://${server_ip}/"

aws s3 cp "$page" "s3://${bucket}/index.html"

echo "Backed up to ${bucket}"