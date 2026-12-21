import sys, random
label = (sys.argv[1] if len(sys.argv) > 1 else "FREE").upper()
random.seed(7)
stars = "".join(f'<circle cx="{random.randint(20,980)}" cy="{random.randint(20,980)}" r="{random.choice([.8,1,1.4,1.8])}" fill="#fff" opacity="{random.choice([.35,.55,.8])}"/>' for _ in range(70))
def spark(x,y,s,c="#ff3b45"):
    return f'<path d="M{x} {y-s} Q{x} {y} {x+s} {y} Q{x} {y} {x} {y+s} Q{x} {y} {x-s} {y} Q{x} {y} {x} {y-s}Z" fill="{c}" opacity=".9"/>'
sparks = spark(215,150,14)+spark(800,120,10)+spark(880,430,12)+spark(130,420,9,"#fff")+spark(770,500,8,"#fff")
svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="1000" viewBox="0 0 1000 1000">
<defs>
  <radialGradient id="bg" cx="50%" cy="52%" r="65%">
    <stop offset="0" stop-color="#2a0709"/><stop offset=".55" stop-color="#0d0203"/><stop offset="1" stop-color="#000"/>
  </radialGradient>
  <linearGradient id="metal" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#ffffff"/><stop offset=".55" stop-color="#f1f1f6"/><stop offset="1" stop-color="#b9bac6"/>
  </linearGradient>
  <linearGradient id="red" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#ff4a52"/><stop offset="1" stop-color="#c3121f"/>
  </linearGradient>
  <filter id="wg" filterUnits="userSpaceOnUse" x="0" y="0" width="1000" height="600">
    <feGaussianBlur in="SourceAlpha" stdDeviation="14" result="b"/>
    <feFlood flood-color="#ff2a36" flood-opacity=".55"/><feComposite in2="b" operator="in" result="g"/>
    <feMerge><feMergeNode in="g"/><feMergeNode in="SourceGraphic"/></feMerge>
  </filter>
  <filter id="rg" filterUnits="userSpaceOnUse" x="0" y="0" width="1000" height="600">
    <feGaussianBlur stdDeviation="7" result="b"/>
    <feMerge><feMergeNode in="b"/><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge>
  </filter>
  <clipPath id="ca"><path id="pa" fill-rule="evenodd" d="M86 0 L144 0 Q152 4 158 20 L230 240 L172 240 L158 196 L72 196 L58 240 L0 240 L72 20 Q78 4 86 0 Z M115 54 L90 142 L140 142 Z"/></clipPath>
  <clipPath id="ct"><path id="pt" d="M0 8 Q115 -10 230 8 L220 62 Q164 50 148 68 Q152 160 146 236 Q115 248 84 236 Q78 160 82 68 Q66 50 10 62 Z"/></clipPath>
  <filter id="blur" filterUnits="userSpaceOnUse" x="-200" y="-200" width="1400" height="1000"><feGaussianBlur stdDeviation="30"/></filter>
</defs>
<rect width="1000" height="1000" fill="url(#bg)"/>
{stars}
<g transform="translate(0,200)">
<ellipse cx="500" cy="330" rx="330" ry="110" fill="#ff1f2d" opacity=".22" filter="url(#blur)"/>
{sparks}

<!-- cat ears -->
<g filter="url(#rg)"><g transform="translate(643,178)" fill="none" stroke="url(#red)" stroke-linecap="round" stroke-linejoin="round">
  <path d="M-104 14 L-100 -70 L-26 -6" stroke-width="8"/>
  <path d="M104 14 L100 -70 L26 -6" stroke-width="8"/>
  <path d="M-80 8 L-80 -42 L-44 -12" stroke-width="4" opacity=".85"/>
  <path d="M80 8 L80 -42 L44 -12" stroke-width="4" opacity=".85"/>
  <path d="M-26 -6 Q0 -18 26 -6" stroke-width="5"/>
</g></g>

<g filter="url(#wg)">
  <!-- A -->
  <g transform="translate(222,170)">
    <path fill-rule="evenodd" fill="url(#metal)" d="M86 0 L144 0 Q152 4 158 20 L230 240 L172 240 L158 196 L72 196 L58 240 L0 240 L72 20 Q78 4 86 0 Z M115 54 L90 142 L140 142 Z"/>
    <path d="M146 140 L204 250" stroke="#0d0203" stroke-width="9" clip-path="url(#ca)"/>
    <path d="M86 0 L144 0" stroke="#fff" stroke-width="3" opacity=".6"/>
  </g>
  <!-- dot -->
  <path d="M488 378 L504 394 L488 410 L472 394 Z" fill="url(#red)"/>
  <!-- T -->
  <g transform="translate(528,170)">
    <path fill="url(#metal)" d="M0 8 Q115 -10 230 8 L220 62 Q164 50 148 68 Q152 160 146 236 Q115 248 84 236 Q78 160 82 68 Q66 50 10 62 Z"/>
    <path d="M20 70 L60 28" stroke="#0d0203" stroke-width="7" clip-path="url(#ct)"/>
    <path d="M0 8 Q115 -10 230 8" stroke="#fff" stroke-width="3" opacity=".6" fill="none"/>
  </g>
</g>

<!-- label -->
<g>
  <path d="M250 482 H350" stroke="url(#red)" stroke-width="4" stroke-linecap="round"/>
  <path d="M650 482 H750" stroke="url(#red)" stroke-width="4" stroke-linecap="round"/>
  <path d="M360 482 l7 -7 l7 7 l-7 7 Z M626 482 l7 -7 l7 7 l-7 7 Z" fill="#ff3b45"/>
  <text x="500" y="505" text-anchor="middle" font-family="'DejaVu Sans','Arial Black',sans-serif" font-weight="900"
   font-size="64" letter-spacing="10" fill="#fff" stroke="#1a0a0b" stroke-width="3" paint-order="stroke">{label}</text>
</g>
</g>
</svg>'''
open("free_square.svg", "w").write(svg)
