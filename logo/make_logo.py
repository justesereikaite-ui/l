import sys
name = sys.argv[1] if len(sys.argv) > 1 else "myscript"
suffix = sys.argv[2] if len(sys.argv) > 2 else "hook"
W, H = 1100, 320
svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
<defs>
  <linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#8b5cff"/><stop offset="1" stop-color="#ff3d9a"/>
  </linearGradient>
  <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#17102b"/><stop offset="1" stop-color="#0a0714"/>
  </linearGradient>
  <filter id="glow" x="-40%" y="-40%" width="180%" height="180%">
    <feGaussianBlur stdDeviation="7" result="b"/>
    <feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge>
  </filter>
</defs>
<rect width="{W}" height="{H}" rx="28" fill="#07050f"/>
<g transform="translate(60,50)">
  <rect width="220" height="220" rx="52" fill="url(#bg)" stroke="url(#g)" stroke-width="4"/>
  <g filter="url(#glow)" fill="none" stroke="url(#g)" stroke-width="16" stroke-linecap="round" stroke-linejoin="round">
    <circle cx="110" cy="50" r="15"/>
    <path d="M110 65 V138 A38 38 0 0 1 34 138 L34 112 M34 138 L18 122"/>
</g>
</g>
<g font-family="'DejaVu Sans','Segoe UI',Arial,sans-serif" font-weight="800" filter="url(#glow)">
  <text x="318" y="178" font-size="84" fill="#f3eeff" letter-spacing="-2">{name}<tspan fill="url(#g)">{suffix}</tspan></text>
</g>
<text x="322" y="222" font-family="'DejaVu Sans Mono',Consolas,monospace" font-size="22" fill="#8b7fb0" letter-spacing="6">SCRIPT  //  HOOKS  //  TOOLS</text>
<rect x="322" y="236" width="200" height="4" rx="2" fill="url(#g)"/>
</svg>'''
open("logo.svg", "w").write(svg)
