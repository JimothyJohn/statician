# GitHub Actions Setup

This workflow deploys infrastructure via CloudFormation and syncs site files to S3 on every push to `main`. Before it can run, you need to configure AWS authentication and a few repository variables.

## 1. Create an IAM OIDC Identity Provider

GitHub Actions authenticates to AWS using OpenID Connect (no long-lived access keys). Create the identity provider once per AWS account:

```bash
aws iam create-open-id-connect-provider \
  --url https://token.actions.githubusercontent.com \
  --client-id-list sts.amazonaws.com \
  --thumbprint-list 6938fd4d98bab03faadb97b34396831e3780aea1
```

Or via the console: **IAM > Identity providers > Add provider > OpenID Connect**, URL `https://token.actions.githubusercontent.com`, audience `sts.amazonaws.com`.

## 2. Create a Least-Privilege IAM Role

Replace `YOUR_GITHUB_ORG/YOUR_REPO` with your actual repo (e.g., `JimothyJohn/statician`).

### Trust policy

This restricts the role so only your repo's `main` branch can assume it:

```bash
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
GITHUB_REPO="YOUR_GITHUB_ORG/YOUR_REPO"

cat > /tmp/trust-policy.json << EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::${ACCOUNT_ID}:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
          "token.actions.githubusercontent.com:sub": "repo:${GITHUB_REPO}:ref:refs/heads/main"
        }
      }
    }
  ]
}
EOF

aws iam create-role \
  --role-name statician-deploy \
  --assume-role-policy-document file:///tmp/trust-policy.json \
  --max-session-duration 3600
```

### Permissions policy

This grants only the specific actions the workflow needs — no `*FullAccess` policies:

```bash
cat > /tmp/deploy-policy.json << 'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "CloudFormation",
      "Effect": "Allow",
      "Action": [
        "cloudformation:CreateStack",
        "cloudformation:UpdateStack",
        "cloudformation:DeleteStack",
        "cloudformation:DescribeStacks",
        "cloudformation:DescribeStackEvents",
        "cloudformation:GetTemplate",
        "cloudformation:CreateChangeSet",
        "cloudformation:DescribeChangeSet",
        "cloudformation:ExecuteChangeSet",
        "cloudformation:DeleteChangeSet",
        "cloudformation:ValidateTemplate"
      ],
      "Resource": "*"
    },
    {
      "Sid": "S3SiteBucket",
      "Effect": "Allow",
      "Action": [
        "s3:CreateBucket",
        "s3:DeleteBucket",
        "s3:PutBucketPolicy",
        "s3:GetBucketPolicy",
        "s3:DeleteBucketPolicy",
        "s3:PutBucketVersioning",
        "s3:GetBucketVersioning",
        "s3:PutEncryptionConfiguration",
        "s3:GetEncryptionConfiguration",
        "s3:PutBucketPublicAccessBlock",
        "s3:GetBucketPublicAccessBlock",
        "s3:PutBucketWebsite",
        "s3:GetBucketWebsite",
        "s3:DeleteBucketWebsite",
        "s3:PutBucketOwnershipControls",
        "s3:GetBucketOwnershipControls",
        "s3:PutLifecycleConfiguration",
        "s3:GetLifecycleConfiguration",
        "s3:PutBucketLogging",
        "s3:GetBucketLogging",
        "s3:PutBucketAcl",
        "s3:GetBucketAcl",
        "s3:PutBucketTagging",
        "s3:GetBucketTagging",
        "s3:GetBucketLocation",
        "s3:ListBucket"
      ],
      "Resource": "arn:aws:s3:::*"
    },
    {
      "Sid": "S3Objects",
      "Effect": "Allow",
      "Action": [
        "s3:PutObject",
        "s3:GetObject",
        "s3:DeleteObject",
        "s3:ListBucket"
      ],
      "Resource": "arn:aws:s3:::*/*"
    },
    {
      "Sid": "CloudFront",
      "Effect": "Allow",
      "Action": [
        "cloudfront:CreateDistribution",
        "cloudfront:UpdateDistribution",
        "cloudfront:DeleteDistribution",
        "cloudfront:GetDistribution",
        "cloudfront:TagResource",
        "cloudfront:CreateInvalidation",
        "cloudfront:CreateOriginAccessControl",
        "cloudfront:UpdateOriginAccessControl",
        "cloudfront:DeleteOriginAccessControl",
        "cloudfront:GetOriginAccessControl",
        "cloudfront:CreateResponseHeadersPolicy",
        "cloudfront:UpdateResponseHeadersPolicy",
        "cloudfront:DeleteResponseHeadersPolicy",
        "cloudfront:GetResponseHeadersPolicy"
      ],
      "Resource": "*"
    },
    {
      "Sid": "ACM",
      "Effect": "Allow",
      "Action": [
        "acm:RequestCertificate",
        "acm:DeleteCertificate",
        "acm:DescribeCertificate",
        "acm:ListTagsForCertificate",
        "acm:AddTagsToCertificate"
      ],
      "Resource": "*"
    },
    {
      "Sid": "Route53",
      "Effect": "Allow",
      "Action": [
        "route53:ChangeResourceRecordSets",
        "route53:GetHostedZone",
        "route53:ListResourceRecordSets",
        "route53:GetChange"
      ],
      "Resource": [
        "arn:aws:route53:::hostedzone/*",
        "arn:aws:route53:::change/*"
      ]
    }
  ]
}
EOF

aws iam put-role-policy \
  --role-name statician-deploy \
  --policy-name statician-deploy-permissions \
  --policy-document file:///tmp/deploy-policy.json
```

Note the role ARN from the output (format: `arn:aws:iam::<ACCOUNT_ID>:role/statician-deploy`).

## 3. Add the Repository Secret

Store the IAM role ARN as a secret. Secrets are encrypted and never exposed in logs.

**GitHub CLI:**
```bash
gh secret set AWS_ROLE_ARN --body "arn:aws:iam::<ACCOUNT_ID>:role/statician-deploy"
```

**Or via the console:** Repository > Settings > Secrets and variables > Actions > New repository secret, name `AWS_ROLE_ARN`.

## 4. Add Repository Variables

These configure which domain and hosted zone to deploy to:

**GitHub CLI:**
```bash
gh variable set DOMAIN_NAME --body "example.com"
gh variable set SUBDOMAIN --body ""
gh variable set HOSTED_ZONE_ID --body "ZXXXXXXXXXXXXX"
```

**Or via the console:** Repository > Settings > Secrets and variables > Actions > Variables tab > New repository variable.

| Variable | Description | Example |
|----------|-------------|---------|
| `DOMAIN_NAME` | Root domain | `example.com` |
| `SUBDOMAIN` | Subdomain prefix (empty for root) | `www`, `app`, or empty |
| `HOSTED_ZONE_ID` | Route53 hosted zone ID | `Z0123456789ABCDEFGHIJ` |

To find your hosted zone ID:
```bash
aws route53 list-hosted-zones --query "HostedZones[?Name=='example.com.'].Id" --output text
```

## 5. Create a GitHub Environment (recommended)

The workflow references a `production` environment, which lets you add approval gates and restrict which branches can deploy:

**GitHub CLI:**
```bash
gh api repos/{owner}/{repo}/environments/production --method PUT
```

**Or via the console:** Repository > Settings > Environments > New environment > name it `production`.

Recommended settings:
- **Required reviewers** — add yourself so deploys require manual approval
- **Deployment branches** — restrict to `main` only

## 6. Done

Push to `main` and the workflow will:

1. Deploy/update the CloudFormation stack (S3, CloudFront, ACM, Route53)
2. Sync `site/` to the S3 bucket
3. Invalidate the CloudFront cache

You can also trigger it manually from the Actions tab using the "Run workflow" button.

## Security summary

This setup follows AWS and GitHub security best practices:

| Control | How |
|---------|-----|
| No long-lived AWS keys | OIDC federation — short-lived tokens only |
| Least-privilege IAM | Inline policy with only required actions |
| Branch-locked deployment | OIDC sub condition restricts to `main` |
| Pinned action versions | Actions referenced by commit SHA, not mutable tag |
| Environment protection | `production` environment enables approval gates |
| Concurrency control | Prevents parallel deploys from racing |
| S3 encryption at rest | AES-256 server-side encryption |
| S3 versioning | Object history preserved, old versions auto-expire at 30 days |
| No public S3 access | All public access blocked; CloudFront OAC is the only reader |
| HTTPS enforced | CloudFront redirects HTTP to HTTPS; HSTS header set |
| Security headers | CSP, X-Frame-Options, X-Content-Type-Options, Referrer-Policy |
| TLS 1.2 minimum | Older protocols rejected at CloudFront edge |
| Access logging | CloudFront logs written to a dedicated encrypted log bucket |
| Deny non-TLS S3 access | Bucket policy denies any request not over HTTPS |

## Troubleshooting

- **"Not authorized to perform sts:AssumeRoleWithWebIdentity"** — the OIDC `sub` condition must match your repo and branch exactly. Double check `GITHUB_REPO` in the trust policy.
- **"Action not allowed"** — the inline policy may be missing a permission. Check the CloudFormation events for the specific action that was denied and add it.
- **Stack stuck in `ROLLBACK_COMPLETE`** — delete it manually (`make destroy` or via console) and re-run.
- **ACM certificate stuck in `PENDING_VALIDATION`** — ensure `HostedZoneId` is correct. CloudFormation handles DNS validation automatically but needs the right zone.
