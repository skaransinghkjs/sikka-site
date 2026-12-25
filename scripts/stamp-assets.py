#!/usr/bin/env python3
"""Stamp /site.css and /app.js links with a content hash so browsers never pair a new page with an old cached file.
Run from the repo root before every commit that changes site.css or app.js:
    python3 -I scripts/stamp-assets.py
scripts/check-site.sh fails if a stamp is out of date."""
import hashlib, re, glob
def h(p): return hashlib.sha256(open(p,'rb').read()).hexdigest()[:8]
stamps={'/site.css':h('site.css'),'/app.js':h('app.js')}
ICONS=['/favicon.ico','/assets/favicon.svg','/assets/favicon-32.png','/assets/apple-touch-icon.png','/assets/logo-144.png']
for i in ICONS: stamps[i]=h(i[1:])
for page in glob.glob('*.html'):
    s=open(page,encoding='utf-8').read(); o=s
    for path,v in stamps.items():
        s=re.sub(r'((?:href|src)=")'+re.escape(path)+r'(?:\?v=[0-9a-f]+)?(")',r'\g<1>'+path+'?v='+v+r'\2',s)
    if s!=o: open(page,'w',encoding='utf-8').write(s); print('stamped',page)
m=open('site.webmanifest').read(); m0=m
for i in ('/assets/icon-192.png','/assets/icon-512.png'):
    m=re.sub(r'"src": "'+re.escape(i)+r'(?:\?v=[0-9a-f]+)?"','"src": "'+i+'?v='+h(i[1:])+'"',m)
if m!=m0: open('site.webmanifest','w').write(m); print('stamped manifest')
print(stamps)
