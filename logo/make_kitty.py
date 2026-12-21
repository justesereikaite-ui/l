import sys
ini = (sys.argv[1] if len(sys.argv) > 1 else "AT").upper()
svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="640" height="640" viewBox="0 0 640 640">
<defs>
  <filter id="glow" x="-50%" y="-50%" width="200%" height="200%">
    <feGaussianBlur in="SourceGraphic" stdDeviation="10" result="b"/>
    <feColorMatrix in="b" type="matrix" values="1 0 0 0 0  .85 0 0 0 .1  .8 0 0 0 .1  0 0 0 .6 0" result="g"/>
    <feMerge><feMergeNode in="g"/><feMergeNode in="SourceGraphic"/></feMerge>
  </filter>
  <filter id="cglow" x="-50%" y="-50%" width="200%" height="200%">
    <feGaussianBlur in="SourceGraphic" stdDeviation="12" result="b"/>
    <feColorMatrix in="b" type="matrix" values="1 0 0 0 0  0 .6 0 0 0  0 0 .5 0 0  0 0 0 .7 0" result="g"/>
    <feMerge><feMergeNode in="g"/><feMergeNode in="SourceGraphic"/></feMerge>
  </filter>
</defs>
<rect width="640" height="640" fill="#000"/>
<g filter="url(#glow)">
  <path d="M185 290 L205 130 L285 200 Q320 192 355 200 L435 130 L455 290 Q470 400 320 420 Q170 400 185 290 Z" fill="#fff" stroke="#fff" stroke-width="8" stroke-linejoin="round"/>
  <path d="M215 175 L255 212 L222 250 Z M425 175 L385 212 L418 250 Z" fill="#f4b8c0"/>
  <path d="M250 300 Q270 272 292 300 Q270 312 250 300 Z M348 300 Q370 272 390 300 Q370 312 348 300 Z" fill="#000"/>
  <path d="M308 328 L332 328 L320 342 Z" fill="#f4a0ac"/>
  <path d="M320 342 Q320 362 300 366 M320 342 Q320 362 340 366" fill="none" stroke="#000" stroke-width="4" stroke-linecap="round"/>
  <g stroke="#fff" stroke-width="4" stroke-linecap="round" fill="none">
    <path d="M175 320 L105 306 M175 340 L100 350 M180 360 L115 392"/>
    <path d="M465 320 L535 306 M465 340 L540 350 M460 360 L525 392"/>
  </g>
</g>
<text x="320" y="545" text-anchor="middle" font-family="'DejaVu Sans Condensed','Impact',sans-serif" font-weight="900"
 font-size="110" letter-spacing="10" fill="#f47560" stroke="#f47560" stroke-width="4" filter="url(#cglow)">{ini[0]}.{ini[1:]}</text>
</svg>'''
open("kitty.svg", "w").write(svg)
