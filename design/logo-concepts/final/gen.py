G='#16181D'
F='#C8F250'
def cuts(w,y1,y2,col):
    return (f'<g fill="none" stroke="{col}" stroke-width="{w}">'
            f'<path d="M108 48V192H116C160 192 194 164 194 122"/>'
            f'<path d="M-32 {y1+10.375}L288 {y1-93.375}M-32 {y2+10.375}L288 {y2-93.375}"/></g>')
def mark(color,w=20,y1=149,y2=190):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256"><title>Kırışıyo</title>'
            f'<mask id="m" maskUnits="userSpaceOnUse" x="0" y="0" width="256" height="256"><circle cx="128" cy="128" r="120" fill="#fff"/>{cuts(w,y1,y2,"#000")}</mask>'
            f'<rect width="256" height="256" fill="{color}" mask="url(#m)"/></svg>')
open('mark.svg','w').write(mark(G))
open('mark-black.svg','w').write(mark('#000'))
open('mark-white.svg','w').write(mark('#fff'))
open('mark-small.svg','w').write(mark(G,24,145,195))
open('app-icon.svg','w').write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256"><rect width="256" height="256" fill="{G}"/>{cuts(20,149,190,F)}</svg>')
