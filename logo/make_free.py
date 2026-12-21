import sys
label = (sys.argv[1] if len(sys.argv) > 1 else "FREE").upper()
stars = "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff" opacity=".7"/>' for x,y,r in
  [(120,60,1.5),(260,40,1),(330,90,1.2),(650,50,1.5),(700,130,1),(90,250,1),(720,300,1.4),(160,380,1),(600,400,1.2),(300,30,1.5)])
svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="800" height="450" viewBox="0 0 800 450">
<defs>
  <filter id="rg" x="-30%" y="-60%" width="160%" height="220%">
    <feGaussianBlur stdDeviation="5" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge>
  </filter>
</defs>
<rect width="800" height="450" fill="#000"/>
{stars}
<g transform="translate(410,110)" filter="url(#rg)">
  <path d="M30 8 L34 -70 L84 -26 Q100 -32 116 -26 L166 -70 L170 8" fill="none" stroke="#d81f2a" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"/>
</g>
<g fill="#fff" stroke="#fff" stroke-width="3" stroke-linejoin="round">
  <path fill-rule="evenodd" transform="translate(205,110)" d="M90 0 L180 190 L138 190 L124 158 L56 158 L42 190 L0 190 Z M90 62 L70 118 L110 118 Z"/>
  <path transform="translate(410,110)" d="M0 0 Q90 -10 180 0 L176 38 Q128 30 116 42 L118 186 Q90 194 62 186 L64 42 Q52 30 4 38 Z"/>
</g>
<circle cx="398" cy="293" r="9" fill="#fff"/>
<text x="400" y="372" text-anchor="middle" font-family="'DejaVu Sans','Arial Black',sans-serif" font-weight="900"
 font-size="62" letter-spacing="6" fill="#fff" stroke="#3a3a3a" stroke-width="2">{label}</text>
</svg>'''
open("free.svg", "w").write(svg)
