#!/bin/bash
# Sets up this desktop on a computer with Arch Linux. Run as your normal user.
#
# Usage: ./install.sh                 everything, in the order below
#        ./install.sh STEP...         only these steps
# Steps: packages aur home fonts input system niri desktop
#
# Can be run again at any time. Files it replaces are kept in ~/.config-backup-DATE.
set -uo pipefail
cd -- "$(dirname -- "$(realpath -- "$0")")"
repo=$PWD
backup=$HOME/.config-backup-$(date +%Y%m%d-%H%M%S)
failed=()

say() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
problem() { printf '\033[1;31m    %s\033[0m\n' "$*"; failed+=("$*"); }
retry() { local i; for i in 1 2 3 4 5; do "$@" && return; sleep 2; done; return 1; }

# put SOURCE TARGET: copies one file, fills in the home folder, keeps what was there.
put() {
    local source=$1 target=$2 new
    new=$(mktemp) || return
    if [ -L "$source" ]; then
        rm -f "$new"; ln -s "$(readlink "$source")" "$new"
    elif grep -qI '@HOME@' "$source"; then
        sed "s|@HOME@|$HOME|g" "$source" >"$new"; chmod --reference="$source" "$new"
    else
        cp -p "$source" "$new"
    fi
    if [[ $source = home/.config/niri*/config.kdl ]]; then
        # The graphics card is named by its slot in the old computer.
        local card
        card=$(sed -n 's/^ *render-drm-device "\(.*\)".*/\1/p' "$new")
        [ -z "$card" ] || [ -e "$card" ] || sed -i 's|^\( *\)render-drm-device|\1// render-drm-device|' "$new"
    fi
    if [ -e "$target" ] || [ -L "$target" ]; then
        if [ -L "$new" ] && [ "$(readlink "$new")" = "$(readlink "$target")" ]; then rm -f "$new"; return; fi
        if [ ! -L "$new" ] && [ ! -L "$target" ] && cmp -s "$new" "$target"; then rm -f "$new"; return; fi
        mkdir -p "$(dirname "$backup/${target#"$HOME"/}")"
        mv "$target" "$backup/${target#"$HOME"/}" || return
    fi
    mkdir -p "$(dirname "$target")" && mv "$new" "$target"
}

put_link() { # put_link POINTS_TO LINK
    [ "$(readlink "$2")" = "$1" ] && return
    if [ -e "$2" ] || [ -L "$2" ]; then
        mkdir -p "$(dirname "$backup/${2#"$HOME"/}")"
        mv "$2" "$backup/${2#"$HOME"/}" || return
    fi
    mkdir -p "$(dirname "$2")" && ln -s "$1" "$2"
}

put_root() { # put_root SOURCE TARGET MODE
    sudo cmp -s "$1" "$2" && return
    sudo mkdir -p "$(dirname "$2")"
    if sudo test -e "$2" && ! sudo test -e "$2.before-dotfiles"; then sudo cp -a "$2" "$2.before-dotfiles"; fi
    # Renamed into place: a program that is running can be replaced this way.
    sudo install -m"$3" "$1" "$2.new" && sudo mv "$2.new" "$2"
}

packages() {
    say "安装官方软件源里的软件"
    put_root system/files/etc/pacman.conf /etc/pacman.conf 644
    retry sudo pacman -Syu || { problem "系统更新没有成功，先检查网络和 /etc/pacman.d/mirrorlist"; return 1; }
    local missing
    missing=$(comm -23 <(sort -u packages/pacman.txt) <(pacman -Slq | sort -u))
    [ -z "$missing" ] || problem "软件源里已经没有: ${missing//$'\n'/ }"
    comm -12 <(sort -u packages/pacman.txt) <(pacman -Slq | sort -u) | retry_packages ||
        problem "有官方软件没有装上，重新运行 ./install.sh packages"
}
retry_packages() { local list; mapfile -t list; retry sudo pacman -S --needed "${list[@]}"; }

aur() {
    say "安装 AUR 里的软件"
    if ! command -v yay >/dev/null; then
        local dir; dir=$(mktemp -d)
        retry git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$dir/yay-bin" &&
            (cd "$dir/yay-bin" && makepkg -si) || { problem "yay 没有装上"; return 1; }
    fi
    local name
    while read -r name; do
        yay -S --needed "$name" </dev/tty || problem "AUR 软件没有装上: $name"
    done <packages/aur.txt
}

home() {
    say "放入个人配置"
    local file
    while IFS= read -r -d '' file; do
        put "$file" "$HOME/${file#home/}" || problem "没有放入: ${file#home/}"
    done < <(find home \( -type f -o -type l \) -print0)
    for file in guides/*.md; do put "$file" "$HOME/${file#guides/}"; done

    local desktop=$HOME/.config/quickshell/desktop units=$HOME/.config/systemd/user
    put_link "$desktop/editors/nvim" "$HOME/.config/nvim"
    put_link "$desktop/niri/traffic-lights.kdl" "$HOME/.config/niri/traffic-lights.kdl"
    for file in desktop-lock.service desktop-shell.service desktop-shell-fallback.service wallpaper-shuffle.service wallpaper-shuffle.timer; do
        put_link "$desktop/systemd/$file" "$units/$file"
    done
    put_link "$desktop/systemd/desktop-shell.service" "$units/graphical-session.target.wants/desktop-shell.service"
    put_link "$desktop/systemd/wallpaper-shuffle.timer" "$units/graphical-session.target.wants/wallpaper-shuffle.timer"
    [ -e "$HOME/.local/bin/nvim" ] || put_link /usr/bin/nvim "$HOME/.local/bin/nvim"
    (. "$HOME/.config/user-dirs.dirs" && for name in ${!XDG_*}; do case $name in *_DIR) mkdir -p "${!name}" ;; esac; done)
    [ ! -d "$backup" ] || echo "    原来的文件保存在 $backup"
}

fonts() {
    say "刷新字体"
    fc-cache -f
    fc-list : family | grep -q 'Maple Mono NF CN' || problem "没有找到 Maple Mono NF CN 字体，运行 yay -S maplemono-nf-cn"
}

input() {
    say "下载输入法词库（约 400 MB）"
    local rime=$HOME/.local/share/fcitx5/rime dir
    mkdir -p "$rime"
    if [ ! -e "$rime/rime_ice.dict.yaml" ]; then
        dir=$(mktemp -d)
        if retry git clone --depth 1 https://github.com/iDvel/rime-ice.git "$dir/rime-ice"; then
            rm -rf "$dir/rime-ice/.git"
            cp -rn "$dir/rime-ice/." "$rime/"
        else
            problem "雾凇拼音词库没有下载成功，重新运行 ./install.sh input"
        fi
        rm -rf "$dir"
    fi
    if [ ! -e "$rime/wanxiang-lts-zh-hans.gram" ]; then
        # Continues where it stopped, so a bad connection only costs time.
        if retry curl -fL -C - -o "$rime/wanxiang.part" https://github.com/amzxyz/rime-wanxiang-data/releases/download/LTS/wanxiang-lts-zh-hans.gram; then
            mv "$rime/wanxiang.part" "$rime/wanxiang-lts-zh-hans.gram"
        else
            problem "整句模型没有下载成功，重新运行 ./install.sh input"
        fi
    fi
}

system() {
    say "放入系统设置"
    local file mode service
    while IFS= read -r file; do
        mode=644; [ ! -x "$file" ] || mode=755
        put_root "$file" "/${file#system/files/}" "$mode" || problem "没有放入: /${file#system/files/}"
    done < <(find system/files -type f)
    local tools=home/.config/quickshell/desktop/tools
    put_root $tools/niri-login /usr/local/bin/niri-login 755
    put_root $tools/niri-glass-check /usr/local/bin/niri-glass-check 755
    put_root $tools/95-niri-glass-check.hook /etc/pacman.d/hooks/95-niri-glass-check.hook 644
    sudo sed -i -E 's/^#((en_US|zh_CN)\.UTF-8 UTF-8)/\1/' /etc/locale.gen
    sudo locale-gen
    sudo localectl set-locale LANG=zh_CN.UTF-8
    sudo usermod -aG input,adbusers "$USER"
    [ "$(getent passwd "$USER" | cut -d: -f7)" = /usr/bin/zsh ] || sudo chsh -s /usr/bin/zsh "$USER"
    while read -r service; do
        sudo systemctl enable "$service" || problem "没有启用: $service"
    done <system/services.txt
}

niri() {
    say "安装带液态玻璃的 niri 和 bennu"
    local dir; dir=$(mktemp -d)
    bsdtar -xf niri-glass/libdisplay-info-0.3.0-1-x86_64.pkg.tar.zst -C "$dir" usr/lib
    put_root "$(realpath "$dir/usr/lib/libdisplay-info.so.3")" /usr/local/lib/niri-glass/libdisplay-info.so.3 755
    cat niri-glass/niri-glass.zst.* | zstd -dqf -o "$dir/niri-glass"
    cat bennu/bennu.zst.* | zstd -dqf -o "$dir/bennu"
    chmod 755 "$dir/niri-glass" "$dir/bennu"
    put_root "$dir/niri-glass" /usr/local/bin/niri-glass 755
    # Programs built for older libraries can stop working after updates.
    if ! /usr/local/bin/niri-glass --version; then
        problem "niri-glass 在这台电脑上无法运行，用 niri-glass/build.sh 重新编译；登录时会先用官方 niri"
    fi
    if "$dir/bennu" --version; then
        put_root "$dir/bennu" /usr/local/bin/bennu 755
        for name in bennu-confine bennu-decoder bennu-searchd; do
            sudo mkdir -p /usr/local/lib/bennu
            sudo ln -sfn "/usr/lib/bennu/$name" "/usr/local/lib/bennu/$name"
        done
    else
        problem "透明版 bennu 无法运行，会使用官方版本"
    fi
    rm -rf "$dir"
}

desktop() {
    say "应用主题"
    local tools=$HOME/.config/quickshell/desktop dir
    dconf load /org/gnome/desktop/ <system/desktop.dconf || problem "桌面字体和主题设置没有写入"
    mkdir -p "$HOME/Pictures/Wallpapers/轮换"
    cp -n assets/wallpapers/*.jpg "$HOME/Pictures/Wallpapers/轮换/"
    local first=$HOME/Pictures/Wallpapers/轮换/丁香花枝.jpg
    [ -e "$HOME/.local/state/desktop-theme/state.json" ] || {
        mkdir -p "$HOME/.local/state/desktop-theme"
        printf '{"mode": "dark", "wallpaper": "%s"}\n' "$first" >"$HOME/.local/state/desktop-theme/state.json"
        # awww needs a running desktop, so the first login sets the wallpaper.
        mkdir -p "$HOME/.config/autostart"
        cat >"$HOME/.config/autostart/first-wallpaper.desktop" <<END
[Desktop Entry]
Type=Application
Name=First wallpaper
Exec=sh -c "sleep 3; awww img '$first' && rm '$HOME/.config/autostart/first-wallpaper.desktop'"
END
    }
    if command -v code >/dev/null; then
        dir=$(mktemp -d)
        python3 "$tools/editors/make-themes.py" "$dir" && code --install-extension "$dir/apple.vsix" --force ||
            problem "VS Code 主题没有装上"
        rm -rf "$dir"
    fi
    systemctl --user daemon-reload
    systemctl --user enable bennu-search.service 2>/dev/null
    "$tools/tools/make-fallback" || problem "备用 niri 配置没有生成"
}

[ "$(id -u)" != 0 ] || { echo "请用普通用户运行，不要加 sudo；需要时脚本会自己问密码" >&2; exit 1; }
steps=("$@")
[ $# -gt 0 ] || steps=(packages aur home fonts input system niri desktop)
for step in "${steps[@]}"; do
    case $step in
        packages|aur|home|fonts|input|system|niri|desktop) "$step" ;;
        *) sed -n '2,8s/^# \{0,1\}//p' "$0"; exit 1 ;;
    esac
done
if [ ${#failed[@]} -gt 0 ]; then
    say "有 ${#failed[@]} 项没有完成"
    printf '    %s\n' "${failed[@]}"
    exit 1
fi
say "完成。重启后在登录界面输入密码，几秒后进入桌面"
