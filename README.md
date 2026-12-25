# Sikka website

Plain static site: HTML + one CSS file + one JS file. No framework, no build step, no dependencies, no third-party requests (system fonts only).

Files: `index.html`, `404.html`, `site.css`, `noscript.css`, `app.js`, `assets/`, `site.webmanifest`, `robots.txt`, `.nojekyll`, `scripts/check-site.sh`.

## Preview
    python3 -m http.server 8765 --bind 127.0.0.1
    open http://127.0.0.1:8765/
(Use a server, not file://, because links and assets are root-relative like `/site.css`.)

## Replace before launch: the Google Form URL
`https://docs.google.com/forms/d/e/REPLACE_WITH_FORM_ID/viewform` appears in `index.html` and `404.html` (the pop-up and the no-JS section, each page twice). Replace every occurrence:

    sed -i '' 's/REPLACE_WITH_FORM_ID/YOUR_REAL_ID/g' index.html 404.html

Then run `scripts/check-site.sh --release`; it fails while the placeholder is still there.

## Checks
    scripts/check-site.sh            # security + link checks
    scripts/check-site.sh --release  # also fails on the form placeholder

## Deploy on GitHub Pages with a custom domain
1. Create a GitHub repo (e.g. `sikka-site`), push this folder to `main`.
2. Repo Settings > Pages > Build and deployment: Source "Deploy from a branch", branch `main`, folder `/ (root)`.
3. Add the `CNAME` file (below), push. In Settings > Pages enter the custom domain too.
4. At your DNS provider: for an apex domain add four A records `185.199.108.153`, `185.199.109.153`, `185.199.110.153`, `185.199.111.153` (and AAAA `2606:50c0:8000::153`, `:8001::153`, `:8002::153`, `:8003::153`); for `www` add a CNAME to `<your-github-user>.github.io`.
5. Wait for the DNS check, then tick "Enforce HTTPS".
6. Do the domain TODOs below.

## Domain TODOs (domain not known yet, so none of this is done)
- **CNAME**: create a file `CNAME` containing only the domain, e.g. `sikka.example` (no protocol, one line).
- **Canonical**: in `index.html` `<head>` add `<link rel="canonical" href="https://DOMAIN/">` and `<meta property="og:url" content="https://DOMAIN/">`.
- **Social images**: change `og:image` and `twitter:image` to absolute `https://DOMAIN/assets/og-image.png` (many scrapers need absolute URLs).
- **sitemap.xml**: create
  `<?xml version="1.0" encoding="UTF-8"?><urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9"><url><loc>https://DOMAIN/</loc></url></urlset>`
  and add `Sitemap: https://DOMAIN/sitemap.xml` to `robots.txt`.
- Update the Privacy page (sikka-legal) to mention the early-access Google Form and that this website is hosted on GitHub Pages (GitHub logs IP addresses).

## Security measures
- CSP via `<meta>` as the first element in `<head>`: `default-src 'none'`, scripts/styles/images/fonts only from `'self'`, `connect-src 'none'`, `form-action 'none'`, `base-uri 'none'`, `object-src 'none'`, `frame-src 'none'`, no `unsafe-inline`/`unsafe-eval`.
- No inline scripts, no `on*=` handlers, no `style=` attributes, no `<style>` blocks. All JS in `/app.js` (`defer`, `addEventListener`).
- No `innerHTML`/`outerHTML`/`document.write`/`eval`; the site has no forms and no user input.
- `location.hash` is only compared exactly with `#early-access`.
- Frame-buster in `app.js` (`top.location = self.location`). Note: a meta CSP cannot set `frame-ancestors`; GitHub Pages cannot send headers, so this is the best available.
- Referrer policy `strict-origin-when-cross-origin`; every external link has `rel="noopener noreferrer"`.
- External hosts allow-listed (enforced by `check-site.sh`): apps.apple.com (Sikka app), docs.google.com/forms, skaransinghkjs.github.io/sikka-legal, mailto link.
- No third-party scripts, fonts, analytics or CDNs. The only data collection is the Google Form, which is on Google's site.

## No-JS behaviour
Android buttons are links to `#early-access`, a section at the bottom of the page. It is hidden by default and shown only through `noscript.css`, which is loaded inside `<noscript>` in `<head>` (so no inline style is needed).
