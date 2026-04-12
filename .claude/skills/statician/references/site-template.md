# Site template reference

Templates and patterns for generating statician site files. The goal is inline-everything, single-request, instant-paint HTML.

## Minimal index.html

```html
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="description" content="ONE-LINE DESCRIPTION OF THE SITE">
  <title>PAGE TITLE</title>
  <style>
    *, *::before, *::after { box-sizing: border-box; }
    html, body { margin: 0; padding: 0; }
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", system-ui, sans-serif;
      font-size: 18px;
      line-height: 1.6;
      color: #1a1a1a;
      background: #fafafa;
      -webkit-font-smoothing: antialiased;
    }
    main {
      max-width: 42rem;
      margin: 0 auto;
      padding: 4rem 1.5rem;
    }
    h1 { font-size: 2.25rem; line-height: 1.2; margin: 0 0 1rem; }
    h2 { font-size: 1.5rem; margin: 2.5rem 0 0.75rem; }
    p  { margin: 0 0 1rem; }
    a  { color: #0055cc; text-decoration: underline; text-underline-offset: 3px; }
    a:hover { text-decoration: none; }
    footer {
      margin-top: 4rem;
      padding-top: 1.5rem;
      border-top: 1px solid #e5e5e5;
      color: #666;
      font-size: 0.9rem;
    }
    @media (prefers-color-scheme: dark) {
      body { color: #ededed; background: #111; }
      a { color: #6cb2ff; }
      footer { border-top-color: #2a2a2a; color: #999; }
    }
  </style>
</head>
<body>
  <main>
    <header>
      <h1>HEADLINE</h1>
      <p>TAGLINE</p>
    </header>

    <section>
      <h2>SECTION HEADING</h2>
      <p>Paragraph copy.</p>
    </section>

    <footer>
      <p>&copy; YEAR &middot; SITE NAME</p>
    </footer>
  </main>
</body>
</html>
```

## Minimal error.html

```html
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="description" content="Page not found">
  <title>404 — Not found</title>
  <style>
    html, body { margin: 0; padding: 0; height: 100%; }
    body {
      display: grid;
      place-items: center;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", system-ui, sans-serif;
      color: #1a1a1a;
      background: #fafafa;
      text-align: center;
      padding: 1.5rem;
    }
    h1 { font-size: 4rem; margin: 0 0 0.5rem; }
    p { font-size: 1.125rem; margin: 0 0 1.5rem; color: #555; }
    a { color: #0055cc; text-decoration: underline; }
    @media (prefers-color-scheme: dark) {
      body { color: #ededed; background: #111; }
      p { color: #999; }
      a { color: #6cb2ff; }
    }
  </style>
</head>
<body>
  <div>
    <h1>404</h1>
    <p>That page doesn't exist.</p>
    <p><a href="/">Back home</a></p>
  </div>
</body>
</html>
```

## Patterns

### Inline SVG icons

Use inline SVG instead of Font Awesome or icon fonts — no extra requests, no CSP issues:

```html
<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
  <path d="M5 12h14M12 5l7 7-7 7"/>
</svg>
```

### Data-URI images for small graphics

For logos or small illustrations, use base64 data URIs so there's no extra request. For photographs, serve them from `/site/*` so they're cached at the edge — `<img src="/photo.jpg" width="800" height="600" alt="...">`.

### Dark mode without JavaScript

`@media (prefers-color-scheme: dark)` respects the OS setting. No toggle, no state. If the user insists on a toggle, put the JS in `site/script.js` — but push back first, since the point of statician is no dynamics.

### Responsive without frameworks

`max-width` on a container, `padding` with `rem`, and one or two `@media (max-width: 600px)` rules for mobile. That's usually enough.

### Multi-page sites

Each page is its own full HTML file in `site/`: `site/about.html`, `site/contact.html`, etc. Link between them with plain `<a href="/about.html">`. Duplicate the `<style>` block in each — yes, duplication, but it keeps every page a single request, which is the whole point.

## What to avoid

| Don't | Why |
|---|---|
| `<link href="https://fonts.googleapis.com/...">` | Blocked by CSP, adds request |
| `<script src="https://cdn.jsdelivr.net/...">` | Blocked by CSP |
| Tailwind via CDN | Blocked by CSP |
| Inline `<script>` | Blocked by CSP (`script-src 'self'` — external file is OK, inline isn't) |
| Google Analytics / Plausible / etc. | Blocked by CSP, adds requests, doesn't match the "static and fast" promise |
| Loading spinners / skeleton screens | Nothing is async; there's nothing to wait for |
| Client-side routing | There are no "routes" — each page is an HTML file |
