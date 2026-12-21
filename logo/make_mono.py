import sys
ini = (sys.argv[1] if len(sys.argv) > 1 else "MS").upper()
svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="640" height="640" viewBox="0 0 640 640">
<defs>
  <linearGradient id="c" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#f77a64"/><stop offset="1" stop-color="#ee6650"/>
  </linearGradient>
  <filter id="glow" x="-50%" y="-50%" width="200%" height="200%">
    <feGaussianBlur in="SourceGraphic" stdDeviation="16" result="b"/>
    <feColorMatrix in="b" type="matrix" values="1 0 0 0 0  0 .6 0 0 0  0 0 .5 0 0  0 0 0 .75 0" result="g"/>
    <feMerge><feMergeNode in="g"/><feMergeNode in="SourceGraphic"/></feMerge>
  </filter>
</defs>
<rect width="640" height="640" fill="#000"/>
<text x="320" y="415" text-anchor="middle" font-family="'DejaVu Sans Condensed','Impact','Arial Narrow',sans-serif"
 font-weight="900" font-size="300" letter-spacing="-14" fill="url(#c)" stroke="url(#c)" stroke-width="10"
 stroke-linejoin="miter" filter="url(#glow)">{ini}</text>
</svg>'''
open("mono.svg", "w").write(svg)
