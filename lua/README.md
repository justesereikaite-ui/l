# Halloween menu (LinoriaLib, Roblox)

`HalloweenMenu.lua` is the single file to execute. It loads LinoriaLib and SaveManager from `violin-suzutsuki/LinoriaLib@main` and has the eye image and sounds embedded as base64.

Rebuild after editing `HalloweenMenu.src.lua` or `assets/`: `python3 lua/build.py`
Regenerate the assets (eye image 160x160 and the synthesized mp3s, needs ffmpeg): `lua/gen_assets.sh`

Executor needs: `loadstring`, `game:HttpGet`, `getgenv`, CoreGui access. For the eye image and sounds also `writefile`, `makefolder` and `getcustomasset`/`getsynasset`; without them the button shows a skull glyph and the menu is silent.
