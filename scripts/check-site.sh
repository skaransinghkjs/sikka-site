#!/usr/bin/env bash
# Usage: scripts/check-site.sh [--release] [site-dir]
# Static security/link checks. --release additionally requires a real Google Form id.
SITE_DIR="$(cd "$(dirname "$0")/.." && pwd)" exec python3 -I - "$@" <<'PY'
import re, sys, os
args=[a for a in sys.argv[1:] if a!='--release']
release='--release' in sys.argv[1:]
root=args[0] if args else os.environ['SITE_DIR']
os.chdir(root)
fails=[]
def bad(m): fails.append(m)
def rd(f): return open(f,encoding='utf-8').read()
pages=['index.html','404.html','early-access.html']
APP='https://apps.apple.com/app/id6843306898'
LEGAL=['https://skaransinghkjs.github.io/sikka-legal/'+x+'.html' for x in ('privacy','terms','support')]
INSTA='https://www.instagram.com/sikka.dailyexpenses/'
OWN='https://sikkaexpense.in'
OWN_OK=(OWN+'/',OWN+'/assets/og-image.png',OWN+'/early-access')
PLAY_OK=('https://groups.google.com/g/sikka/about','https://play.google.com/apps/internaltest/4699989819095018686','https://play.google.com/apps/testing/com.sikkaexpense.app')
FORM=re.compile(r'^https://docs\.google\.com/forms/d/e/([A-Za-z0-9_-]+)/viewform$')
ATTR=re.compile(r'''\b(href|src|action|srcset|data|poster|content)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>"']+))''',re.I|re.S)
for pg in pages:
    if not os.path.exists(pg): bad(f'{pg} missing'); continue
    h=rd(pg)
    # CSP first element after <head>
    m=re.search(r'<head[^>]*>\s*(<[^>]+>)',h,re.I|re.S)
    csp_tag=m.group(1) if m else ''
    if not re.match(r'<meta\s+http-equiv\s*=\s*["\']Content-Security-Policy["\']',csp_tag,re.I): bad(f'{pg}: CSP meta is not the first element in <head>')
    cm=re.search(r'content\s*=\s*"([^"]*)"',csp_tag,re.S)
    csp=cm.group(1) if cm else ''
    if not csp: bad(f'{pg}: CSP content missing')
    if '*' in csp: bad(f'{pg}: CSP contains *')
    if re.search(r'\bdata:|\bblob:|\bhttps?:(?!//)|unsafe-inline|unsafe-eval',csp,re.I): bad(f'{pg}: CSP has data:/http:/unsafe-*')
    for need in ("default-src 'none'","script-src 'self'","style-src 'self'","connect-src 'none'","object-src 'none'","base-uri 'none'","form-action 'none'"):
        if need not in csp: bad(f'{pg}: CSP missing {need}')
    if re.search(r'<[^>]*?\son[a-z]+\s*=',h,re.I|re.S): bad(f'{pg}: inline on*= handler')
    if re.search(r'<[^>]*?\sstyle\s*=',h,re.I|re.S): bad(f'{pg}: inline style= attribute')
    if re.search(r'<style\b',h,re.I): bad(f'{pg}: <style> block')
    for sm in re.finditer(r'<script\b([^>]*)>',h,re.I|re.S):
        a=sm.group(1)
        sm2=re.search(r'\bsrc\s*=\s*(?:"([^"]*)"|\'([^\']*)\'|(\S+))',a,re.I)
        if not sm2: bad(f'{pg}: inline <script>'); continue
        src=(sm2.group(1) or sm2.group(2) or sm2.group(3))
        if not re.match(r'^/[^/]',src): bad(f'{pg}: external/odd script src {src}')
    for am in re.finditer(r'<(\w+)\b([^>]*)>',h,re.S):
        tag,attrs=am.group(1).lower(),am.group(2)
        for x in ATTR.finditer(attrs):
            name=x.group(1).lower(); val=(x.group(2) if x.group(2) is not None else x.group(3) if x.group(3) is not None else x.group(4)).strip()
            if name=='content' and not (tag=='meta' and re.search(r'(property|name)\s*=\s*["\']?(og:image|og:url|twitter:image)["\']',attrs,re.I)): continue
            if name in('data','poster','srcset'): bad(f'{pg}: unexpected {name}= on <{tag}>'); continue
            if val.startswith('//'): bad(f'{pg}: protocol-relative URL {val}'); continue
            if val.startswith('#') or re.match(r'^/[^/]',val) or val=='/' or val=='mailto:s.karankjs@gmail.com': continue
            if val in (APP,INSTA,*LEGAL,*OWN_OK,*PLAY_OK): continue
            fm=FORM.match(val)
            if fm:
                if release and fm.group(1)=='REPLACE_WITH_FORM_ID': bad(f'{pg}: Google Form placeholder still present (release)')
                continue
            if tag in('script','img','link','iframe','source','audio','video','embed','object'): bad(f'{pg}: external <{tag}> {name}={val}')
            else: bad(f'{pg}: {name}= not allow-listed: {val}')
    # external anchors need rel + only target _blank allowed with rel
    for am in re.finditer(r'<a\b([^>]*)>',h,re.S|re.I):
        a=am.group(1)
        if re.search(r'href\s*=\s*["\']?https?://',a,re.I) and not re.search(r'rel\s*=\s*"noopener noreferrer"',a): bad(f'{pg}: external link without rel="noopener noreferrer"')
    # anchors
    for t in set(re.findall(r'href\s*=\s*"#([^"]+)"',h)):
        if not re.search(r'\bid\s*=\s*"%s"'%re.escape(t),h): bad(f'{pg}: anchor #{t} has no target')
    # asset stamps must match the file contents
    import hashlib
    for path in ('/site.css','/app.js','/favicon.ico','/assets/favicon.svg','/assets/favicon-32.png','/assets/apple-touch-icon.png'):
        want=hashlib.sha256(open('.'+path,'rb').read()).hexdigest()[:8]
        for mm in re.finditer(r'(?:href|src)="'+re.escape(path)+r'(\?v=([0-9a-f]+))?"',h):
            if mm.group(2)!=want: bad(f'{pg}: {path} stamp is stale or missing (run: python3 -I scripts/stamp-assets.py)')
    # local files
    for f in set(re.findall(r'(?:href|src|content)\s*=\s*"(/[^/"#][^"#]*)',h)):
        fp=f.split('?')[0]
        if not (os.path.exists('.'+fp) or os.path.exists('.'+fp+'.html')): bad(f'{pg}: missing file {f}')
    if re.search(r'\bREPLACE_WITH_FORM_ID\b',h) and release: pass
js=rd('app.js')
for pat in (r'\bFunction\s*\(',r'\beval\s*\(',r'setTimeout\s*\(\s*["\']',r'setInterval\s*\(\s*["\']',r'innerHTML',r'outerHTML',r'insertAdjacentHTML',r'document\s*\.\s*write'):
    if re.search(pat,js): bad(f'app.js: forbidden {pat}')
if re.search(r'unsafe-inline',rd('site.css')): bad('site.css odd')
if release:
    if not os.path.exists('CNAME'): bad('CNAME file missing')
    elif rd('CNAME').strip()!='sikkaexpense.in': bad('CNAME is not sikkaexpense.in')
if release and 'rel="canonical"' not in rd('index.html'): print('NOTE: no canonical link yet')
if fails:
    for f in dict.fromkeys(fails): print('FAIL:',f)
    sys.exit(1)
print('OK')
PY
