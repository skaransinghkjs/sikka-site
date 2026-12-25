#!/usr/bin/env bash
# Usage: scripts/check-site.sh [--release]
# Static checks for the Sikka site. --release also fails if the Google Form placeholder is still present.
set -u
cd "$(dirname "$0")/.."
fail=0
bad(){ echo "FAIL: $1"; fail=1; }
HTML="index.html 404.html"

grep -nEi '<[^>]+\son[a-z]+\s*=' $HTML && bad "inline event handler attribute"
grep -nEi '<[^>]+\sstyle\s*=' $HTML && bad "inline style attribute"
grep -nEi '<style' $HTML && bad "<style> block"
grep -nEi '<script(\s[^>]*)?>' $HTML | grep -v 'src=' && bad "inline <script>"
grep -nE 'innerHTML|outerHTML|document\.write|eval\(|insertAdjacentHTML' app.js && bad "unsafe DOM API in app.js"
grep -q 'Content-Security-Policy' index.html || bad "CSP meta missing"
grep -nEi "unsafe-inline|unsafe-eval" $HTML && bad "CSP weakened"

# external links: allow-list
hrefs=$(grep -ohE 'href="[^"]+"' $HTML | sed 's/^href="//;s/"$//' | sort -u)
while IFS= read -r h; do
  case "$h" in
    "#"*|/*|"") ;;
    https://apps.apple.com/app/id6843306898) ;;
    https://docs.google.com/forms/*) ;;
    https://skaransinghkjs.github.io/sikka-legal/privacy.html|https://skaransinghkjs.github.io/sikka-legal/terms.html|https://skaransinghkjs.github.io/sikka-legal/support.html) ;;
    mailto:s.karankjs@gmail.com) ;;
    *) bad "href not on allow-list: $h" ;;
  esac
done <<< "$hrefs"
# every external link has rel
grep -oE '<a [^>]*href="https?://[^"]*"[^>]*>' $HTML | grep -v 'rel="noopener noreferrer"' && bad "external link without rel=noopener noreferrer"

# internal anchors resolve (index.html)
for a in $(grep -oE 'href="#[^"]+"' index.html | sed 's/href="#//;s/"//' | sort -u); do
  grep -q "id=\"$a\"" index.html || bad "anchor #$a has no target"
done
# local files referenced exist
for f in $(grep -ohE '(href|src|content)="/[^"]+"' $HTML | sed -E 's/^[a-z]+="//;s/"$//;s/#.*//' | sort -u); do
  [ "$f" = "/" ] || [ -e ".$f" ] || bad "missing file $f"
done

if [ "${1:-}" = "--release" ]; then
  if grep -n "REPLACE_WITH_FORM_ID" index.html 404.html; then bad "Google Form placeholder REPLACE_WITH_FORM_ID still present (release)"; fi
  [ -f CNAME ] || echo "NOTE: no CNAME file yet"
  grep -q 'rel="canonical"' index.html || echo "NOTE: no canonical link yet"
fi
[ $fail -eq 0 ] && echo "OK" || exit 1
