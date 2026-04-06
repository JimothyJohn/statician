#!/usr/bin/env bash
set -euo pipefail

# Usage: ./scripts/deploy.sh [stack-name]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SITE_DIR="${SCRIPT_DIR}/../site"
STACK_NAME="${1:-statician}"

# Fetch both outputs in a single API call
OUTPUTS=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --query "Stacks[0].Outputs" \
    --output json)

BUCKET=$(echo "$OUTPUTS" | python3 -c "import sys,json; print(next(o['OutputValue'] for o in json.load(sys.stdin) if o['OutputKey']=='BucketName'))")
DISTRIBUTION_ID=$(echo "$OUTPUTS" | python3 -c "import sys,json; print(next(o['OutputValue'] for o in json.load(sys.stdin) if o['OutputKey']=='DistributionId'))")

echo "Deploying to s3://${BUCKET}..."
aws s3 sync "$SITE_DIR" "s3://${BUCKET}" \
    --delete \
    --cache-control "max-age=3600" \
    --exclude ".DS_Store"

echo "Invalidating CloudFront cache..."
aws cloudfront create-invalidation \
    --distribution-id "$DISTRIBUTION_ID" \
    --paths "/*" \
    --query 'Invalidation.Id' \
    --output text

echo "Deploy complete."
