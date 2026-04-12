# statician

AWS-native static site infrastructure template. Deploys an S3-hosted static website with CloudFront CDN, ACM SSL, and Route53 DNS using CloudFormation — plus a Claude Code skill that builds and deploys sites from natural-language descriptions.

## Architecture

```
Route53 (example.com) → CloudFront (HTTPS/CDN) → S3 (static files)
```

## Two ways to use this repo

### 1. Natural-language flow (via the Claude Code skill)

Install the skill once, then just describe the site you want in any Claude Code session.

```bash
./install-skill.sh
```

Then in Claude Code:

> statician, build me a coming-soon page for my bakery at bakery.example.com

The skill handles AWS discovery, scaffolding, file generation, and deploy. See [`.claude/skills/statician/README.md`](.claude/skills/statician/README.md) for details.

### 2. Manual flow

If you want to drive the template yourself:

**Prerequisites**
- AWS CLI configured (`aws configure`)
- Route53 hosted zone for your domain

**Setup**

```bash
cp .env.example .env
# Edit .env with your DOMAIN_NAME, SUBDOMAIN (optional), HOSTED_ZONE_ID
```

**Deploy**

```bash
make validate   # check template
make deploy     # create or update stack (5–15 min on first run)
make sync       # upload site/ to S3 + invalidate CloudFront
```

## Deploying to a subdomain

Set `SUBDOMAIN` in your `.env`:

```
DOMAIN_NAME=example.com
SUBDOMAIN=app
HOSTED_ZONE_ID=ZXXXXXXXXXXXXX
```

Deploys to `app.example.com`.

## Commands

| Command | Description |
|---------|-------------|
| `make validate` | Validate CloudFormation template |
| `make deploy`   | Create or update the stack |
| `make sync`     | Sync site files to S3 + invalidate CloudFront |
| `make status`   | Check stack status |
| `make outputs`  | Show stack outputs (URLs, bucket name, etc.) |
| `make destroy`  | Empty buckets and delete stack |

## Project structure

```
.
├── Makefile                         # sources .env and drives all deploy commands
├── .env.example                     # config template — copy to .env and fill in
├── cloudformation/
│   └── static-site.yaml             # S3, CloudFront, ACM, Route53
├── scripts/
│   └── deploy.sh                    # S3 sync + CloudFront invalidation
├── site/
│   ├── index.html
│   ├── error.html
│   └── styles.css
├── .claude/skills/statician/        # the Claude Code skill (versioned here)
└── install-skill.sh                 # installs the skill into ~/.claude/skills/
```

## Teardown

```bash
make destroy
```
