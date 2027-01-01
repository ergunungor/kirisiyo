import subprocess, os
B,F='#16181D','#C8F250'
T='M108 48V192H116C160 192 194 164 194 122'
L=['M-10 152.25L266 62.7','M-10 193.25L266 103.7']
def p(d,w,c): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}"/>'
# 1: çizgiler gövdeyi iki yanında boşluk bırakarak keser
v1=p(T,22,F)+''.join(p(l,30,B)+p(l,18,F) for l in L)
# 2: iki kesik ₺'yi baştan başa doğrar
v2=p('M108 40V200H116C168 200 206 166 206 123',30,F)+p(L[0],14,B)+p(L[1],14,B)
# 3: ikon üç dilime ayrılır ve dilimler kayar
body=p('M108 40V198H116C166 198 202 166 202 124',28,F)
def band(i,pts,dx): return f'<clipPath id="k{i}"><polygon points="{pts}"/></clipPath><g transform="translate({dx} 0)"><g clip-path="url(#k{i})">{body}</g></g>'
v3=(band(0,'-60,-60 316,-60 316,40.5 -60,162.5',16)+band(1,'-60,176.5 316,54.5 316,81.5 -60,203.5',0)+band(2,'-60,217.5 316,95.5 316,316 -60,316',-16))
W,H=1100,420
s=f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" font-family="-apple-system, Helvetica"><rect width="{W}" height="{H}" fill="#F4F4F4"/>'
for i,(n,a) in enumerate([("1 · Çizgiler gövdeyi keser",v1),("2 · ₺ doğranmış",v2),("3 · Dilimler kaymış",v3)]):
    x=70+i*340
    s+=f'<svg x="{x}" y="50" width="280" height="280" viewBox="0 0 256 256"><clipPath id="r{i}"><rect width="256" height="256" rx="57"/></clipPath><g clip-path="url(#r{i})"><rect width="256" height="256" fill="{B}"/>{a}</g></svg><text x="{x+140}" y="372" text-anchor="middle" font-size="22" font-weight="600" fill="#1B1B1B">{n}</text>'
open('cuts.svg','w').write(s+'</svg>')
subprocess.run(["/Applications/Google Chrome.app/Contents/MacOS/Google Chrome","--headless","--disable-gpu",f"--window-size={W},{H}",f"--screenshot={os.getcwd()}/cuts.png",f"file://{os.getcwd()}/cuts.svg"],capture_output=True)
