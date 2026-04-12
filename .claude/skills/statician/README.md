# statician skill

A Claude Code skill for building and deploying minimal, fast static websites to AWS from a natural-language description.

## What it does

When invoked, the skill:

1. Interviews you briefly about what the site should contain
2. Auto-discovers your Route53 hosted zone via `aws route53 list-hosted-zones` (or walks you through buying a domain if you don't have one)
3. Scaffolds a self-contained project in a target directory: `Makefile`, `cloudformation/static-site.yaml`, `scripts/deploy.sh`, `.env`, and a `site/` directory
4. Generates minimal, fast HTML/CSS — inline styles, system fonts, no JS unless necessary, CSP-compatible
5. Runs `make validate && make deploy && make sync` to deploy to S3 + CloudFront + Route53 + ACM

## Installation

From the repo root:

```bash
./install-skill.sh
```

This copies the skill into `~/.claude/skills/statician/` where Claude Code will discover it. Re-run the script any time you pull updates to re-sync.

## Usage

In a Claude Code session, ask explicitly by name:

- "statician, build me a landing page for my bakery"
- "use statician to deploy a coming-soon page"
- "run statician"

The skill does **not** trigger on generic "make me a website" requests — you have to name it.

## Prerequisites

- AWS CLI installed and configured with admin-ish credentials (S3, CloudFront, ACM, Route53, IAM)
- A domain you own (or the willingness to buy one — the skill walks you through Route53's domain registration)
- `make` and `python3` available locally

## Configuration

All deploy config lives in a `.env` file inside each project the skill scaffolds:

```
DOMAIN_NAME=example.com
SUBDOMAIN=                  # leave blank for root domain
HOSTED_ZONE_ID=ZXXXXXXXXXXXXX
STACK_NAME=statician
```

See `assets/.env.example` for the full template.

## Files

```
.claude/skills/statician/
├── SKILL.md              # the skill definition
├── README.md             # this file
├── references/
│   └── site-template.md  # HTML/CSS patterns for generating sites
└── assets/               # files copied into each scaffolded project
    ├── .env.example
    ├── Makefile
    ├── cloudformation/static-site.yaml
    └── scripts/deploy.sh
```
