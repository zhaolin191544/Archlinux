# 我的 Arch Linux 桌面

类 macOS 的 niri 桌面：液态玻璃、Quickshell 顶栏和 Dock、红黄绿窗口按钮、mac 键位、雾凇拼音、Neovim / VS Code / Zed 统一主题。

## 恢复到一台电脑

1. 先用 `archinstall` 装好最基本的 Arch：建一个有 sudo 权限的普通用户，选好显卡驱动、引导程序和 NetworkManager，**不用选桌面**。
2. 用这个用户登录，联网后运行：

```bash
sudo pacman -S --needed git
git clone https://github.com/zhaolin191544/Archlinux.git ~/Archlinux
~/Archlinux/install.sh
```

3. 重启。登录后默认进入液态玻璃桌面；它启动不了时会自动改用官方 niri。
4. 第一次打开终端时会问要不要装 zsh 插件，按 `y`。第一次打开 Neovim 会自动下载插件，等它完成。

用户名不同也可以，脚本会自动换成新的主目录。脚本可以重复运行，也可以只运行其中几步：

| 步骤 | 做什么 |
|---|---|
| `packages` | 更新系统，安装官方软件源里的软件 |
| `aur` | 安装 AUR 软件、字体、图标和鼠标指针 |
| `home` | 放入个人配置 |
| `fonts` | 刷新字体 |
| `input` | 下载输入法词库和整句模型（约 400 MB） |
| `system` | 键位、登录界面、语言、系统服务 |
| `niri` | 安装带液态玻璃的 niri 和 bennu |
| `desktop` | 主题、壁纸、VS Code 主题 |

例如 `./install.sh home desktop`。被替换的个人文件保存在 `~/.config-backup-日期`，被替换的系统文件在原位置，名字后面多了 `.before-dotfiles`。

## 更新备份

改了配置以后运行：

```bash
~/Archlinux/backup.py --push
```

它只复制脚本里列出的文件；发现像密码、密钥或邮箱的内容会停下，不上传。

## 壁纸

`~/Pictures/Wallpapers/轮换` 里的图片每 30–90 分钟随机换一张，Super+Shift+W 立即换。往里面放图就会加入轮换。`backup.py` 不会自动上传新放的图；想公开备份的，自己复制到 `assets/wallpapers`。[图片来源](assets/wallpapers/README.md)

## 没有放进来的东西

这个仓库是公开的，下面这些要自己另外保存或重新登录：

- Clash 的订阅和代理设置
- 浏览器、微信、Telegram、Spotify、Obsidian 等软件的账号和数据
- SSH、GPG 和各种 API 密钥
- fastfetch 里的照片，以及 `assets/wallpapers` 以外的壁纸
- 输入法记住的个人词汇
- 文档、代码等个人文件

fastfetch 需要一张 `~/.config/fastfetch/logo.jpg`，换电脑后自己放一张。

## 只适合原来那台电脑的设置

`system/this-machine/` 里的文件不会自动安装，只作参考：

- `default/grub`、`mkinitcpio.conf`：为 RTX 4090 和这块主板设的启动参数
- `disable-spurious-wakeup`：解决技嘉 X870E 关机后自己开机的问题

如果是在**原来那台电脑**上重装，再把它们放回去：

```bash
cd ~/Archlinux/system/this-machine
sudo cp -r etc usr /
sudo systemctl enable disable-spurious-wakeup
sudo mkinitcpio -P
sudo grub-mkconfig -o /boot/grub/grub.cfg
```

显示器设置在 `~/.config/niri/modules/outputs.kdl`，写的是 DP-1、2560×1440。别的显示器会用默认设置，可以用 `nwg-displays` 调整。`packages/hardware.txt` 是原来那台电脑的内核、显卡驱动和引导程序，脚本不安装。

## 自己编译的程序

- **niri-glass**：[niri](https://github.com/YaLTeR/niri) 加上液态玻璃和红黄绿按钮。`niri-glass/BASE` 是官方版本号，`niri-glass.patch` 是全部改动。编译好的程序因系统更新而无法运行时，用 `niri-glass/build.sh` 重新编译。
- **bennu**：[Bennu](https://github.com/nsjsv/Bennu) 0.6.1 的透明窗口版。当时的源码没有保留，`bennu/bennu.zst.*`（切成小块方便上传）是唯一一份成品。`bennu/bennu-glass.patch` 是从编辑记录里找回来的改动，缺少改过的 `vendor/softbuffer`，不能直接编译，只供参考。

两个项目都使用 GPL-3.0 许可证。Dock 里的软件图标归各自的公司所有。

## 使用说明

- [快捷键](guides/快捷键说明.md)
- [输入法](guides/输入法使用指南.md)
- [从 macOS 过来的适应指南](guides/Arch适应指南.md)
