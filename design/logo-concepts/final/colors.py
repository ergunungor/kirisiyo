import subprocess, os
exec(open('gen.py').read().split("open('mark.svg'")[0])
opts=[("1 · Zümrüt (şu an)","#0B7A45","#FFFFFF"),("2 · Mürekkep + limon","#16181D","#C8F250"),
      ("3 · Kobalt","#2344E0","#FFFFFF"),("4 · Mercan","#F0533C","#FFFFFF"),
      ("5 · Patlıcan + şeftali","#3B1F4A","#FFC2A1"),("6 · Güneş sarısı","#FFC928","#1D1B16")]
W,H=1100,800
s=f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" font-family="-apple-system, Helvetica"><rect width="{W}" height="{H}" fill="#F4F4F4"/>'
for i,(n,bg,fg) in enumerate(opts):
    x=70+(i%3)*340; y=50+(i//3)*370
    s+=(f'<clipPath id="c{i}"><rect x="{x}" y="{y}" width="280" height="280" rx="63"/></clipPath>'
        f'<g clip-path="url(#c{i})"><g transform="translate({x} {y}) scale({280/256})"><rect width="256" height="256" fill="{bg}"/>{cuts(20,149,190,fg)}</g></g>'
        f'<text x="{x+140}" y="{y+318}" text-anchor="middle" font-size="22" font-weight="600" fill="#1B1B1B">{n}</text>')
open('colors.svg','w').write(s+'</svg>')
subprocess.run(["/Applications/Google Chrome.app/Contents/MacOS/Google Chrome","--headless","--disable-gpu",f"--window-size={W},{H}",f"--screenshot={os.getcwd()}/colors.png",f"file://{os.getcwd()}/colors.svg"],capture_output=True)
