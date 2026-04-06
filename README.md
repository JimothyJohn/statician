# statician

AWS-native static site infrastructure template. Deploys an S3-hosted static website with CloudFront CDN, ACM SSL, and Route53 DNS using CloudFormation.

## Architecture

```
Route53 (advin.io) → CloudFront (HTTPS/CDN) → S3 (static files)
```

## Prerequisites

- AWS CLI configured (`aws configure`)
- Route53 hosted zone for your domain (e.g., `advin.io`)

## Quick Start

1. **Configure parameters:**
   ```bash
   cp cloudformation/params.json.example cloudformation/params.json
   # Edit params.json with your domain and hosted zone ID
   ```

2. **Deploy infrastructure:**
   ```bash
   make validate   # check template
   make deploy     # create or update stack
   ```

3. **Deploy site files:**
   ```bash
   make sync
   ```

## Deploying a subdomain

Set `Subdomain` in your params.json:

```json
{
  "ParameterKey": "Subdomain",
  "ParameterValue": "app"
}
```

This deploys to `app.advin.io`.

## Commands

| Command | Description |
|---------|-------------|
| `make validate` | Validate CloudFormation template |
| `make deploy` | Create or update the stack |
| `make sync` | Sync site files to S3 + invalidate CloudFront |
| `make status` | Check stack status |
| `make outputs` | Show stack outputs (URLs, bucket name, etc.) |
| `make destroy` | Empty buckets and delete stack |

## Project Structure

```
.
├── Makefile
├── cloudformation/
│   ├── static-site.yaml        # S3, CloudFront, ACM, Route53
│   └── params.json.example
├── scripts/
│   └── deploy.sh               # S3 sync + CloudFront invalidation
└── site/
    ├── index.html
    ├── error.html
    └── styles.css
```

## Teardown

```bash
make destroy
```
# statician
# statician
