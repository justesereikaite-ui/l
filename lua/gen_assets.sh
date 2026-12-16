#!/usr/bin/env bash
# Regenerates lua/assets/* from /home/user/l/eye.jpg and synthesized audio. Requires ffmpeg with libmp3lame.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p assets
ffmpeg -y -loglevel error -i ../eye.jpg -vf "scale=160:160" -q:v 4 assets/eye.jpg
enc() { ffmpeg -y -loglevel error -f lavfi -i "$2" -ac 1 -ar 22050 -c:a libmp3lame -b:a 56k "assets/$1.mp3"; }
PI=3.14159265
enc click "aevalsrc='0.9*sin(2*$PI*(170*t-500*t*t))*exp(-t*28)':d=0.2:s=22050"
enc tab   "aevalsrc='0.6*sin(2*$PI*(900*t-3000*t*t))*exp(-t*40)+0.2*(random(0)*2-1)*exp(-t*60)':d=0.12:s=22050"
enc on    "aevalsrc='0.6*sin(2*$PI*(420*t+900*t*t))*exp(-t*22)':d=0.18:s=22050"
enc off   "aevalsrc='0.6*sin(2*$PI*(520*t-900*t*t))*exp(-t*22)':d=0.18:s=22050"
enc close "aevalsrc='(random(0)*2-1)*0.5*exp(-t*9)*(0.5+0.5*sin(2*$PI*6*t))+0.5*sin(2*$PI*(280*t-300*t*t))*exp(-t*7)':d=0.5:s=22050"
enc open  "aevalsrc='0.9*sin(2*$PI*(70*t-30*t*t))*exp(-t*4.5)+(random(0)*2-1)*0.25*exp(-t*9)+0.11*min(1,t*12)*exp(-t*1.6)*(sin(2*$PI*233*t)+sin(2*$PI*277*t)+sin(2*$PI*349*t))':d=1.6:s=22050"
