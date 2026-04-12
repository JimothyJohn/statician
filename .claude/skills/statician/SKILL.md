---
name: statician
description: Build and deploy a minimal, high-performance static website to AWS (S3 + CloudFront + Route53 + ACM) from a natural-language description. Manually invoked only — use when the user explicitly asks for "statician", says something like "deploy a static site with statician", or asks this skill to build them a website end-to-end. Do NOT trigger for generic "make me a website" requests unless statician is named.
---

# statician

End-to-end workflow for turning a plain-English description into a deployed static website on AWS. You interview the user for the site content, auto-discover AWS details via the CLI, scaffold the project, generate the site files, and deploy — reading all configuration from a local `.env` file.

## Core principles

Statician sites are **minimal, static, and fast**. Keep these in mind when generating HTML/CSS:

- **Everything renders on first paint.** No client-side routing, no dynamic content swapping, no scroll-triggered reveals, no late-loading skeletons. The user should see the final page state the instant the HTML parses.
- **One HTTP request if possible.** Inline CSS in a `<style>` tag. No external fonts, no CDNs, no analytics, no frameworks. If you must include JavaScript, keep it in `site/script.js` and reference it with `<script src="/script.js">`.
- **System fonts only.** `font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", system-ui, sans-serif;` — no Google Fonts, no `@font-face`.
- **No layout shift.** Set explicit width/height on images. Avoid lazy-loading above the fold.
- **Semantic HTML.** `<header>`, `<main>`, `<section>`, `<footer>`, a `<title>`, a `<meta name="description">`, and a viewport meta tag.
- **CSP-compatible.** The CloudFormation template enforces a strict Content Security Policy: `default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self'; connect-src 'self'`. This means: **no inline `<script>` tags, no remote scripts/styles/fonts, no external images.** Inline CSS is allowed. Data-URI images are allowed. Anything external will be blocked by the browser.

Why these rules: statician sites live behind CloudFront with aggressive caching and a strict CSP. External resources either break the CSP or defeat the caching. The entire point is that the page is instantly delivered from the edge, fully rendered, with no surprises.

## Configuration via .env

Statician projects are configured entirely through a `.env` file at the project root. The `Makefile` sources it automatically. The relevant variables:

```
AWS_REGION=us-east-1
AWS_PROFILE=default
DOMAIN_NAME=example.com          # required — the root domain you own in Route53
SUBDOMAIN=                       # optional — leave blank for root, or e.g. "www", "app"
HOSTED_ZONE_ID=ZXXXXXXXXXXXXX    # required — Route53 hosted zone ID
STACK_NAME=statician             # CloudFormation stack name
```

The full template with comments lives at `assets/.env.example`.

## Workflow

### 1. Understand what goes on the site

Ask a short, focused set of questions — only what you actually need to write the content:

- What's the site about? (one sentence)
- What content should it show? (headline, tagline, a few sections, contact, links)
- Any tone or vibe? (professional, playful, brutalist, warm, etc.)
- Any must-have content they already have? (copy, image data, specific links)

Skip anything they already told you in their opening message. Don't pad the interview.

### 2. Pick a target directory

- **If the current working directory is the statician repo itself** (contains this skill's source at `.claude/skills/statician/`), default to `./sites/<project-slug>/`. The `sites/` directory is gitignored and acts as a playground for locally-scaffolded sites.
- **Otherwise**, default to `./<project-slug>/` (a new folder in the current directory).

Slugify the project name from what the user asked for (lowercase, dashes). If unclear, ask once: "Where should I scaffold the project? Default is `<default>`."

### 3. Scaffold the project

Copy bundled files from this skill's `assets/` directory into the target:

```
<target>/
├── .env                    # generated from .env.example, filled in from step 4
├── .env.example            # copied from assets/
├── Makefile                # copied from assets/
├── cloudformation/
│   └── static-site.yaml    # copied from assets/
├── scripts/
│   └── deploy.sh           # copied from assets/, chmod +x
└── site/
    ├── index.html          # generated in step 5
    └── error.html          # generated in step 5
```

The skill assets live at `<this-skill-dir>/assets/`. Use `cp` so the target project is fully self-contained and version-controllable on its own.

### 4. Fill in .env

Start by copying `assets/.env.example` to `<target>/.env`, then fill in `DOMAIN_NAME`, `SUBDOMAIN`, and `HOSTED_ZONE_ID`. Auto-discover these from AWS in parallel:

```bash
aws sts get-caller-identity
aws route53 list-hosted-zones --output json
```

From `list-hosted-zones`:
- If exactly **one** zone exists, use it. `DOMAIN_NAME` is `Name` with the trailing dot stripped. `HOSTED_ZONE_ID` is `Id` with the `/hostedzone/` prefix stripped.
- If **multiple** zones exist, ask the user which domain to deploy to, then look up the corresponding zone ID.
- If **zero** zones exist, follow the "No domain yet" flow below.
- If the AWS call **fails** (auth error, missing perms), prompt the user: "I couldn't reach AWS. Please open `<target>/.env` and fill in `DOMAIN_NAME`, `SUBDOMAIN` (optional), and `HOSTED_ZONE_ID` manually. You can find the hosted zone ID under AWS Console → Route53 → Hosted Zones, or by running `aws route53 list-hosted-zones` once credentials are configured."

Ask the user for `SUBDOMAIN` unless they already said what they want. Common answers: blank (root domain), `www`, `app`, or a project name.

Write the final values into `<target>/.env`.

#### No domain yet: guide the user to buy one

If `list-hosted-zones` returns empty, the user needs a domain before deploying. Offer to walk them through it. Two paths:

**Option A — Buy through Route53 (simplest, end-to-end managed).** Tell the user:

> You can buy a domain directly from AWS. It auto-creates the hosted zone, so there's no DNS setup to wire up later.
>
> 1. Open AWS Console → Route53 → **Registered domains** → **Register domains**.
> 2. Search for the domain you want and pick an available name (`.com` is typically ~$13/year).
> 3. Fill in the registrant contact info (required by ICANN).
> 4. Complete payment. Registration takes a few minutes to complete.
> 5. Once it shows up under **Registered domains**, come back and I'll pick up from here.
>
> Alternatively, if you'd like to do this on the command line, run: `aws route53domains check-domain-availability --domain-name <name>.com` to check, then `aws route53domains register-domain ...` to buy.

**Option B — Bring an existing domain from another registrar (GoDaddy, Namecheap, Cloudflare, etc.).** Tell the user:

> If you already own the domain elsewhere, create a hosted zone in Route53 and point your registrar's nameservers at it:
>
> 1. Run: `aws route53 create-hosted-zone --name <your-domain.com> --caller-reference $(date +%s)`
> 2. Note the four NS records AWS gives you.
> 3. Log in to your current registrar and replace the existing nameservers with those four.
> 4. Propagation usually takes 10–60 minutes. Once `dig NS <your-domain.com>` returns the AWS nameservers, come back and I'll continue.

Wait for the user to tell you they're done, then re-run `list-hosted-zones` and proceed.

### 5. Generate the site files

Write `site/index.html` and `site/error.html` inline-everything style. See `references/site-template.md` for a minimal starting template and examples of the "inline everything" pattern you should follow.

Each HTML file must include:
- `<!DOCTYPE html>`, `<html lang="en">`
- `<meta charset="utf-8">`, `<meta name="viewport" content="width=device-width, initial-scale=1">`
- A `<title>` that matches the site's purpose
- A `<meta name="description">` — write one, don't skip it
- An inline `<style>` block with a reset, typography, layout, and dark-mode via `@media (prefers-color-scheme: dark)`
- Semantic body content

`error.html` is a stripped-down 404 page with a link back to `/`.

Do NOT add: Google Analytics, Tailwind, React, jQuery, Font Awesome, web fonts, CDN favicons, or meta pixels. If the user asks for one of these, briefly explain the CSP restriction and offer an inline alternative (e.g., SVG icons, data-URI images).

### 6. Deploy

Once the user has expressed willingness to publish (e.g., "deploy it", "ship it", "yes, go"), run the full pipeline **without further confirmation**:

```bash
cd <target>
make validate
make deploy
make sync
make outputs
```

- `make validate` — checks the CloudFormation template parses.
- `make deploy` — creates or updates the stack. **First run takes 5–15 minutes** because of ACM certificate DNS validation and CloudFront provisioning. Tell the user to expect the wait so they don't think anything is stuck.
- `make sync` — uploads `site/*` to S3 and invalidates the CloudFront cache.
- `make outputs` — prints the stack outputs. Surface the `SiteURL` to the user so they can click it.

### 7. Handle failures

- **ACM validation pending**: cert validation via DNS can take 5–30 minutes on first deploy. If `make deploy` times out, re-running usually works.
- **Hosted zone mismatch**: if `DOMAIN_NAME` doesn't match the zone for `HOSTED_ZONE_ID`, CloudFormation fails fast. Re-check `.env`.
- **Bucket name collision**: bucket name equals the FQDN. If it's already taken in another AWS account, the user has to pick a different `SUBDOMAIN`.
- **Permissions**: the caller needs S3, CloudFront, ACM, Route53, and IAM perms. If deploy fails with AccessDenied, surface the exact error — don't paper over it.

If anything fails, stop and report. Don't invent fixes.

## Eval / local-preview mode

If the user says "don't deploy, just show me" or the skill is running as part of an eval/test, skip AWS entirely:

1. Scaffold files and generate `site/index.html` + `site/error.html` as normal.
2. Skip `.env` AWS discovery — still write a placeholder `.env` from `.env.example` if asked.
3. Start a local preview: `python3 -m http.server 8000 --directory <target>/site` (in the background) OR tell the user to open `<target>/site/index.html` in their browser directly.
4. Report the path to the generated files so the user can inspect them.

Skip steps 6 and 7 in this mode.

## References

- `references/site-template.md` — minimal HTML/CSS starter and common patterns
- `assets/.env.example` — configuration template
- `assets/cloudformation/static-site.yaml` — read if you need to understand the CSP, outputs, or resources created
- `assets/Makefile` — all deploy commands
