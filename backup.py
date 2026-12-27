#!/usr/bin/env python3
"""Copies this computer's settings into the repository.

Usage: ./backup.py          update the files and show what changed
       ./backup.py --push   also commit and upload

The repository is public. Only what is listed here is copied, photos never
are, and the upload stops when something looks like a password or key.
"""
import fnmatch, hashlib, os, pathlib, re, shutil, subprocess, sys

HOME = pathlib.Path.home()
REPO = pathlib.Path(__file__).resolve().parent
CONFIG = """niri niri-fallback quickshell/desktop kitty ghostty matugen bennu waybar mako fuzzel hypr
btop cava fastfetch wireplumber fontconfig nwg-look qt5ct qt6ct xsettingsd gtk-3.0 gtk-4.0 fcitx5
zed/settings.json zed/themes Code/User/settings.json chrome-flags.conf mimeapps.list user-dirs.dirs
user-dirs.locale systemd/user/niri.service.d systemd/user/niri-glass.service.d""".split()
FILES = [f".config/{name}" for name in CONFIG] + """.zshrc .p10k.zsh .gtkrc-2.0
.local/bin/glass-launchpad .local/bin/glass-memo .local/bin/glass-panel .local/bin/glass-spotlight
.local/bin/shot .local/bin/tailscale-status .local/share/applications/glass-editor.desktop
.local/share/applications/tailscale.desktop .local/share/icons/hicolor/256x256/apps/tailscale.png
.local/share/systemd/user/niri-glass.service .local/share/fcitx5/themes .local/share/fonts/framework7-icons
.local/share/fcitx5/rime/default.custom.yaml .local/share/fcitx5/rime/rime_ice.custom.yaml""".split()
SKIP = ["*.bak*", "__pycache__", ".git", "docs", ".superpowers", "cached_layouts", "backup", "*.new", "*.old"]
# Pictures are left out unless they are icons: wallpapers and logos can be private photos.
PICTURES = {".jpg", ".jpeg", ".png", ".webp", ".gif", ".heic", ".mp4"}
ICONS = ("/icons/", "/themes/")
GUIDES = ["快捷键说明.md", "Arch适应指南.md", "输入法使用指南.md"]
# source: what install.sh puts back. this-machine/ is only for reading.
SYSTEM = ["/etc/keyd/default.conf", "/etc/greetd/config.toml", "/etc/pam.d/greetd", "/etc/pacman.conf",
          "/usr/share/wayland-sessions/niri-glass.desktop", "/usr/local/bin/niri-glass-session"]
MACHINE = ["/etc/default/grub", "/etc/mkinitcpio.conf", "/etc/udev/rules.d/90-disable-spurious-wakeup.rules",
           "/etc/systemd/system/disable-spurious-wakeup.service", "/usr/local/sbin/disable-spurious-wakeup"]
# Depends on the processor, graphics card and boot loader; the installer of the new system chooses these.
HARDWARE = re.compile(r"^(linux(-lts|-zen)?(-headers)?|linux-firmware.*|(intel|amd)-ucode|nvidia.*|lib32-nvidia.*|grub|efibootmgr|os-prober|memtest86.*|base)$")
# Used by the desktop, but on this computer only there through other packages or by hand.
ALSO = """neovim ripgrep tree-sitter-cli python-cairo python-gobject playerctl socat xdg-user-dirs unzip go""".split()
DCONF = ["interface", "wm/preferences"]
SECRET = re.compile(rb"""gh[pousr]_[A-Za-z0-9]{30}|github_pat_|sk-[A-Za-z0-9_-]{20}|AKIA[0-9A-Z]{16}|BEGIN [A-Z ]*PRIVATE KEY
    |tskey-|(?i:(?:api[_-]?key|secret|token|passw(?:or)?d)["']?\s*[:=]\s*["'][^"'\s$]{8,})
    |[A-Za-z0-9._%+-]+@(?:gmail|outlook|hotmail|qq|163|126|foxmail|icloud|linlin)\.[a-z]+""", re.X)


def run(*args, **more):
    return subprocess.run(args, check=True, capture_output=True, text=True, **more).stdout


def clean(name, data):
    """Text without this computer's user name; install.sh fills in the new one."""
    if b"\0" in data:
        return data
    data = data.replace(str(HOME).encode(), b"@HOME@")
    if name == "mimeapps.list":  # Telegram makes a new name for its entry every time
        data = b"".join(line for line in data.splitlines(True) if b"userapp-" not in line)
    return re.sub(rb"[A-Za-z0-9._%+-]+@gmail\.com", b"you@example.com", data)


def copy(source, target):
    name = source.name
    if any(fnmatch.fnmatch(name, pattern) for pattern in SKIP):
        return
    if source.is_symlink() and not str(source.readlink()).startswith("/usr/"):
        return  # links between our own files are made by install.sh
    if source.is_symlink():
        target.parent.mkdir(parents=True, exist_ok=True)
        target.symlink_to(source.readlink())
    elif source.is_dir():
        for child in sorted(source.iterdir()):
            copy(child, target / child.name)
    elif source.exists():
        if source.suffix.lower() in PICTURES and not any(part in str(source) for part in ICONS):
            print("没有备份图片:", source)
            return
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(clean(name, source.read_bytes()))
        target.chmod(0o755 if os.access(source, os.X_OK) else 0o644)
    else:
        print("不存在，跳过:", source)


def packages():
    out = REPO / "packages"
    native = sorted(set(run("pacman", "-Qqen").split() + ALSO))
    (out / "pacman.txt").write_text("\n".join(p for p in native if not HARDWARE.match(p)) + "\n")
    (out / "hardware.txt").write_text("\n".join(p for p in native if HARDWARE.match(p)) + "\n")
    aur = [p for p in run("pacman", "-Qqem").split() if not p.endswith("-debug") and p != "yay-bin"]
    # Installed by hand on this computer, but the AUR has them too.
    aur += ["apple-fonts", "maplemono-nf-cn", "whitesur-icon-theme", "apple_cursor"]
    (out / "aur.txt").write_text("\n".join(sorted(set(aur))) + "\n")
    (out / "vscode.txt").write_text(run("code", "--list-extensions"))


def niri():
    source = HOME / "niri"
    out = REPO / "niri-glass"
    base = run("git", "-C", source, "merge-base", "HEAD", "main").strip()
    (out / "BASE").write_text(base + "\n")
    (out / "niri-glass.patch").write_text(
        re.sub(r"^(From: .*)<.*>$", r"\1<noreply@example.com>", run("git", "-C", source, "format-patch", "--stdout", base), flags=re.M))
    lib = pathlib.Path("/var/cache/pacman/pkg/libdisplay-info-0.3.0-1-x86_64.pkg.tar.zst")
    if lib.exists():
        shutil.copyfile(lib, out / lib.name)
    program("niri-glass", out)


def program(name, out):
    """Keeps a program built on this computer, without debug data and compressed."""
    binary = pathlib.Path("/usr/local/bin") / name
    digest = hashlib.sha256(binary.read_bytes()).hexdigest() + "\n"
    stamp = out / f"{name}.sha256"
    if not stamp.exists() or stamp.read_text() != digest:
        run("strip", "-o", out / name, binary)
        run("zstd", "-19", "-T0", "-qf", "--rm", out / name)
        # In small parts: a slow connection breaks before one large file is through.
        for old in out.glob(f"{name}.zst.*"):
            old.unlink()
        run("split", "-b", "2M", "-d", out / f"{name}.zst", out / f"{name}.zst.")
        (out / f"{name}.zst").unlink()
        stamp.write_text(digest)


def secrets():
    bad = []
    for path in REPO.rglob("*"):
        if ".git" in path.relative_to(REPO).parts or not path.is_file() or path.is_symlink() or path == REPO / "backup.py":
            continue
        data = path.read_bytes()
        if b"\0" not in data:
            bad += [f"{path.relative_to(REPO)}:{data[:m.start()].count(10) + 1}" for m in SECRET.finditer(data)]
    return bad


def main():
    for folder in ("home", "system", "guides"):
        shutil.rmtree(REPO / folder, ignore_errors=True)
    for name in FILES:
        copy(HOME / name, REPO / "home" / name)
    for name in GUIDES:
        copy(HOME / name, REPO / "guides" / name)
    for name in SYSTEM:
        copy(pathlib.Path(name), REPO / "system/files" / name[1:])
    for name in MACHINE:
        copy(pathlib.Path(name), REPO / "system/this-machine" / name[1:])
    (REPO / "system/services.txt").write_text("greetd\nkeyd\nNetworkManager\nratbagd\nsystemd-timesyncd\ntailscaled\n")
    text = "".join(re.sub(r"^\[/\]", f"[{key}]", run("dconf", "dump", f"/org/gnome/desktop/{key}/"), flags=re.M) for key in DCONF)
    (REPO / "system/desktop.dconf").write_text(text)
    packages()
    niri()
    program("bennu", REPO / "bennu")
    bad = secrets()
    if bad:
        sys.exit("像是密码、密钥或邮箱，先处理再上传:\n  " + "\n  ".join(bad))
    git = lambda *args: run("git", "-C", REPO, *args)
    git("add", "-A")
    print(git("diff", "--cached", "--stat").strip().splitlines()[-1:] or "没有变化")
    if "--push" in sys.argv[1:]:
        git("reset", "-q")
        parts = [["bennu/" + p.name] for p in sorted((REPO / "bennu").glob("*.zst.*"))]
        parts += [["niri-glass/" + p.name] for p in sorted((REPO / "niri-glass").glob("*.zst.*"))]
        parts += [["assets/wallpapers/" + p.name] for p in sorted((REPO / "assets/wallpapers").glob("*.jpg"))]
        for paths in [*parts, ["-A"]]:  # the settings last, when all parts are there
            git("add", *paths)
            if git("diff", "--cached", "--name-only"):
                git("commit", "-m", f"Update {paths[0]}" if paths != ["-A"] else "Update settings")
        push()


def push():
    """Uploads one commit at a time, so that a broken connection only repeats one."""
    git = lambda *args: run("git", "-C", REPO, *args)
    known = subprocess.run(["git", "-C", REPO, "rev-parse", "-q", "--verify", "origin/main"], capture_output=True, text=True).stdout.strip()
    commits = git("rev-list", "--reverse", f"{known}..HEAD" if known else "HEAD").split()
    for number, commit in enumerate(commits, 1):
        for _ in range(8):
            print(f"上传 {number}/{len(commits)}", flush=True)
            try:
                if not subprocess.run(["git", "-C", REPO, "push", "-q", "origin", f"{commit}:refs/heads/main"], timeout=180).returncode:
                    break
            except subprocess.TimeoutExpired:
                print("太慢，重试这一块", flush=True)
        else:
            sys.exit("上传没有完成；已经传上去的不用重传，稍后再运行一次")
    print("全部上传完成")


main()
