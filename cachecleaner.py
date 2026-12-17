#!/usr/bin/env python3
"""cachecleaner - clears cache/temp locations on Windows, Linux and macOS.

Default is a dry run: it only reports what would be removed.
Use --apply to actually delete. Python 3.9+, standard library only.
"""
from __future__ import annotations

import argparse
import glob
import os
import shutil
import subprocess
import sys
from dataclasses import dataclass, field
from pathlib import Path

# ---------------------------------------------------------------- targets

@dataclass
class Target:
    name: str
    group: str                      # system | browser | gpu | dev | trash
    patterns: list[str]             # glob patterns; matched dirs/files are emptied
    needs_admin: bool = False
    remove_matches: bool = False    # True: delete matched files themselves (e.g. thumbcache_*.db)


def _env(name: str) -> str | None:
    return os.environ.get(name) or None


def windows_targets() -> list[Target]:
    local = _env("LOCALAPPDATA") or ""
    roaming = _env("APPDATA") or ""
    root = _env("SystemRoot") or r"C:\Windows"
    temp = _env("TEMP") or ""
    sd = lambda *p: os.path.join(*p)
    browsers = []
    for label, base in (
        ("Chrome", sd(local, "Google", "Chrome", "User Data")),
        ("Edge", sd(local, "Microsoft", "Edge", "User Data")),
        ("Brave", sd(local, "BraveSoftware", "Brave-Browser", "User Data")),
        ("Opera", sd(roaming, "Opera Software", "Opera Stable")),
    ):
        browsers.append(Target(
            f"{label} cache", "browser",
            [sd(base, "*", sub) for sub in ("Cache", "Code Cache", "GPUCache", "Service Worker", "CacheStorage")]
            + [sd(base, sub) for sub in ("ShaderCache", "GrShaderCache")]))
    browsers.append(Target("Firefox cache", "browser", [
        sd(local, "Mozilla", "Firefox", "Profiles", "*", "cache2"),
        sd(local, "Mozilla", "Firefox", "Profiles", "*", "startupCache")]))
    return [
        Target("User temp", "system", [temp, sd(local, "Temp")]),
        Target("Windows temp", "system", [sd(root, "Temp")], needs_admin=True),
        Target("Prefetch", "system", [sd(root, "Prefetch")], needs_admin=True),
        Target("Windows Update downloads", "system", [sd(root, "SoftwareDistribution", "Download")], needs_admin=True),
        Target("INetCache", "system", [sd(local, "Microsoft", "Windows", "INetCache")]),
        Target("Thumbnail/icon cache", "system",
               [sd(local, "Microsoft", "Windows", "Explorer", "thumbcache_*.db"),
                sd(local, "Microsoft", "Windows", "Explorer", "iconcache_*.db")], remove_matches=True),
        Target("Crash dumps / WER", "system", [sd(local, "CrashDumps"),
               sd(local, "Microsoft", "Windows", "WER"),
               sd(_env("ProgramData") or r"C:\ProgramData", "Microsoft", "Windows", "WER")]),
        Target("D3D shader cache", "gpu", [sd(local, "D3DSCache")]),
        Target("NVIDIA shader caches", "gpu", [sd(local, "NVIDIA", "DXCache"), sd(local, "NVIDIA", "GLCache"),
               sd(local, "NVIDIA Corporation", "NV_Cache")]),
        Target("AMD shader caches", "gpu", [sd(local, "AMD", "DxCache"), sd(local, "AMD", "GLCache"),
               sd(local, "AMD", "VkCache")]),
        Target("pip cache", "dev", [sd(local, "pip", "Cache")]),
        Target("npm cache", "dev", [sd(local, "npm-cache")]),
        Target("NuGet cache", "dev", [sd(local, "NuGet", "v3-cache")]),
        *browsers,
    ]


def linux_targets() -> list[Target]:
    home = str(Path.home())
    cache = _env("XDG_CACHE_HOME") or os.path.join(home, ".cache")
    return [
        Target("User cache (~/.cache: browsers, pip, mesa/nvidia shaders, ...)", "system", [os.path.join(cache, "*")]),
        Target("Thumbnails (legacy)", "system", [os.path.join(home, ".thumbnails", "*")]),
        Target("npm cache", "dev", [os.path.join(home, ".npm", "_cacache")]),
        Target("Firefox cache (legacy path)", "browser", [os.path.join(home, ".mozilla", "firefox", "*", "cache2")]),
        Target("Package manager cache", "system", ["/var/cache/apt/archives/*.deb", "/var/cache/pacman/pkg/*",
                                                  "/var/cache/dnf/*"], needs_admin=True),
        Target("System temp (/var/tmp)", "system", ["/var/tmp/*"], needs_admin=True),
        Target("Trash", "trash", [os.path.join(_env("XDG_DATA_HOME") or os.path.join(home, ".local", "share"),
                                               "Trash", sub, "*") for sub in ("files", "info")]),
    ]


def macos_targets() -> list[Target]:
    home = str(Path.home())
    return [
        Target("User caches", "system", [os.path.join(home, "Library", "Caches", "*")]),
        Target("User logs", "system", [os.path.join(home, "Library", "Logs", "*")]),
        Target("Trash", "trash", [os.path.join(home, ".Trash", "*")]),
        Target("npm cache", "dev", [os.path.join(home, ".npm", "_cacache")]),
    ]


def targets_for_platform() -> list[Target]:
    if sys.platform.startswith("win"):
        return windows_targets()
    if sys.platform == "darwin":
        return macos_targets()
    return linux_targets()

# ---------------------------------------------------------------- logic

@dataclass
class Result:
    files: int = 0
    bytes: int = 0
    failed: int = 0
    errors: list[str] = field(default_factory=list)


def human(n: int) -> str:
    size = float(n)
    for unit in ("B", "KB", "MB", "GB", "TB"):
        if size < 1024 or unit == "TB":
            return f"{size:.0f} {unit}" if unit == "B" else f"{size:.1f} {unit}"
        size /= 1024
    return f"{n} B"


def is_admin() -> bool:
    try:
        if os.name == "nt":
            import ctypes
            return bool(ctypes.windll.shell32.IsUserAnAdmin())
        return os.geteuid() == 0
    except Exception:
        return False


def protected_paths() -> set[str]:
    """Paths that must never be deleted as a whole, even if a pattern resolves to them."""
    prot = {os.path.realpath(str(Path.home())), os.path.realpath(os.path.abspath(os.sep))}
    for var in ("SystemRoot", "ProgramFiles", "ProgramFiles(x86)", "USERPROFILE", "SystemDrive"):
        v = _env(var)
        if v:
            prot.add(os.path.realpath(v))
    return prot


def remove_entry(path: str, apply: bool, res: Result) -> None:
    """Delete one file or a whole directory tree. Symlinks are unlinked, never followed."""
    try:
        if os.path.islink(path) or os.path.isfile(path):
            size = os.lstat(path).st_size
            if apply:
                os.unlink(path)
            res.files += 1
            res.bytes += size
            return
        if os.path.isdir(path):
            for dirpath, dirnames, filenames in os.walk(path, topdown=False, followlinks=False):
                for fn in filenames + [d for d in dirnames if os.path.islink(os.path.join(dirpath, d))]:
                    remove_entry(os.path.join(dirpath, fn), apply, res)
                if apply:
                    try:
                        os.rmdir(dirpath)
                    except OSError:
                        pass  # not empty because some file was locked; already counted as failed
    except OSError as e:
        res.failed += 1
        if len(res.errors) < 20:
            res.errors.append(f"{path}: {e.strerror or e}")


def clean_target(t: Target, apply: bool, prot: set[str]) -> Result:
    res = Result()
    for pattern in t.patterns:
        if not pattern:
            continue
        for match in glob.glob(pattern):
            real = os.path.realpath(match)
            if real in prot:
                res.errors.append(f"refused protected path: {match}")
                continue
            if t.remove_matches or any(ch in pattern for ch in "*?[") or not os.path.isdir(match):
                remove_entry(match, apply, res)
            else:
                # plain directory pattern: empty it, keep the directory itself
                try:
                    for child in os.listdir(match):
                        remove_entry(os.path.join(match, child), apply, res)
                except OSError as e:
                    res.failed += 1
                    res.errors.append(f"{match}: {e.strerror or e}")
    return res


def extra_actions(apply: bool, include_trash: bool) -> None:
    if os.name == "nt":
        print("\n[DNS resolver cache]", "flushing" if apply else "would run: ipconfig /flushdns")
        if apply:
            subprocess.run(["ipconfig", "/flushdns"], check=False)
        if include_trash:
            print("[Recycle Bin]", "emptying" if apply else "would empty")
            if apply:
                import ctypes
                # SHERB_NOCONFIRMATION | SHERB_NOPROGRESSUI | SHERB_NOSOUND
                ctypes.windll.shell32.SHEmptyRecycleBinW(None, None, 0x7)


def run_gui() -> None:
    import threading
    import tkinter as tk
    from tkinter import messagebox, scrolledtext, ttk

    admin = is_admin()
    targets = [t for t in targets_for_platform()]
    root = tk.Tk()
    root.title("Cache Cleaner" + (" (admin)" if admin else ""))
    root.geometry("760x560")
    left = ttk.Frame(root, padding=8)
    left.pack(side="left", fill="y")
    ttk.Label(left, text="Targets").pack(anchor="w")
    vars_: list[tuple[tk.BooleanVar, Target]] = []
    for t in targets:
        usable = admin or not t.needs_admin
        v = tk.BooleanVar(value=usable and t.group != "trash")
        label = t.name + ("" if usable else " (needs admin)")
        cb = ttk.Checkbutton(left, text=label, variable=v, state="normal" if usable else "disabled")
        cb.pack(anchor="w")
        vars_.append((v, t))
    right = ttk.Frame(root, padding=8)
    right.pack(side="right", fill="both", expand=True)
    log = scrolledtext.ScrolledText(right, state="disabled", height=20)
    status = ttk.Label(right, text="Ready")
    bar = ttk.Frame(right)
    bar.pack(fill="x")
    log.pack(fill="both", expand=True, pady=6)
    status.pack(anchor="w")
    busy = {"on": False}

    def put(msg: str) -> None:
        def _w() -> None:
            log.configure(state="normal")
            log.insert("end", msg + "\n")
            log.see("end")
            log.configure(state="disabled")
        root.after(0, _w)

    def work(apply: bool) -> None:
        prot = protected_paths()
        total = Result()
        for v, t in vars_:
            if not v.get():
                continue
            r = clean_target(t, apply, prot)
            put(f"{t.name}: {'removed' if apply else 'would remove'} {r.files} files, {human(r.bytes)}"
                + (f", {r.failed} locked/denied" if r.failed else ""))
            total.files += r.files
            total.bytes += r.bytes
            total.failed += r.failed
        if apply:
            extra_actions(True, any(v.get() and t.group == "trash" for v, t in vars_))
        summary = f"Total: {total.files} files, {human(total.bytes)}" + ("" if apply else " reclaimable")
        put(summary)
        busy["on"] = False
        root.after(0, lambda: status.configure(text=summary))

    def start(apply: bool) -> None:
        if busy["on"]:
            return
        if apply and not messagebox.askyesno("Confirm", "Permanently delete the selected caches?"):
            return
        busy["on"] = True
        status.configure(text="Working..." )
        threading.Thread(target=work, args=(apply,), daemon=True).start()

    ttk.Button(bar, text="Scan (preview)", command=lambda: start(False)).pack(side="left")
    ttk.Button(bar, text="Clean", command=lambda: start(True)).pack(side="left", padx=6)
    root.mainloop()


def main() -> int:
    ap = argparse.ArgumentParser(description="Clear cache and temp files. Dry run unless --apply is given.")
    ap.add_argument("--apply", action="store_true", help="actually delete (default: report only)")
    ap.add_argument("--include-trash", action="store_true", help="also empty trash / recycle bin")
    ap.add_argument("--only", nargs="+", metavar="GROUP",
                    help="limit to groups: system browser gpu dev trash")
    ap.add_argument("--skip", nargs="+", metavar="GROUP", default=[], help="skip these groups")
    ap.add_argument("--list", action="store_true", help="list targets and exit")
    if len(sys.argv) == 1:
        try:
            import tkinter  # noqa: F401
        except ImportError:
            print("tkinter not available; running CLI dry run (see --help).\n")
        else:
            run_gui()
            return 0
    args = ap.parse_args()

    admin = is_admin()
    targets = targets_for_platform()
    if args.list:
        for t in targets:
            print(f"[{t.group}] {t.name}{' (admin)' if t.needs_admin else ''}")
            for p in t.patterns:
                print("    ", p)
        return 0

    prot = protected_paths()
    mode = "APPLY" if args.apply else "DRY RUN (nothing deleted; add --apply)"
    print(f"cachecleaner on {sys.platform} - {mode}\n")
    total = Result()
    for t in targets:
        if t.group == "trash" and not args.include_trash:
            continue
        if args.only and t.group not in args.only:
            continue
        if t.group in args.skip:
            continue
        if t.needs_admin and not admin:
            print(f"- {t.name}: skipped (needs administrator/root)")
            continue
        r = clean_target(t, args.apply, prot)
        verb = "removed" if args.apply else "would remove"
        print(f"- {t.name}: {verb} {r.files} files, {human(r.bytes)}"
              + (f", {r.failed} in use/denied" if r.failed else ""))
        for e in r.errors[:3]:
            print(f"    ! {e}")
        total.files += r.files
        total.bytes += r.bytes
        total.failed += r.failed
    if not args.only or "system" in args.only:
        extra_actions(args.apply, args.include_trash)
    print(f"\nTotal: {total.files} files, {human(total.bytes)}"
          f"{'' if args.apply else ' reclaimable'}; {total.failed} skipped (locked or denied).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
