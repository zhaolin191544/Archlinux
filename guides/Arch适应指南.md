# Arch 适应指南 —— 写给从 macOS 过来的你

配套文档：[快捷键说明.md](./快捷键说明.md)（键位已全部 mac 化，先看那份）。

---

## 一、心智模型的三个转变

1. **滚动更新，没有"大版本"**。Arch 没有 macOS 那种年度升级，`sudo pacman -Syu`
   就是全部。一周跑一两次即可；**不要只装单个包不更新系统**（部分更新会把依赖
   拆坏，这是 Arch 第一大坑）。
2. **包管理器就是 App Store**。装软件先想 pacman/yay，而不是去官网下载安装包。
3. **一切皆文本配置**。mac 上藏在设置界面里的东西，这里是 `~/.config/` 下的
   文件，改完大多立即生效。你这台机器的桌面配置全在 `~/.config/niri/`。

---

## 二、包管理（对应 mac 的 brew）

| 你想做的事 | brew 写法 | 这台机器的写法 |
|---|---|---|
| 装软件 | `brew install x` | `sudo pacman -S x` |
| 装 AUR 软件（社区源，量大管饱） | `brew install --cask x` | `yay -S x` |
| 更新全部 | `brew upgrade` | `sudo pacman -Syu`（AUR 一起：`yay`） |
| 搜索 | `brew search x` | `pacman -Ss x` 或 `yay x` |
| 卸载（含无用依赖） | `brew uninstall x` | `sudo pacman -Rns x` |
| 看装了什么 | `brew list` | `pacman -Qqe` |
| 这文件是谁的 | — | `pacman -Qo /path/file` |
| 清理旧包缓存 | `brew cleanup` | `sudo paccache -r` |

要点：

- **AUR**（yay 装的那些）是用户共享的构建脚本，主流软件基本都有
  （你机器上的 chrome、wechat、spotify 都来自 AUR）。装冷门 AUR 包前扫一眼
  PKGBUILD 是好习惯。
- 更新后偶尔出现 `.pacnew` 文件（新版默认配置），用
  `pacman -Qo` 无关，跑 `sudo pacdiff` 逐个合并即可（pacman-contrib 已装）。
- 镜像变慢：`sudo reflector --country China --latest 10 --sort rate --save /etc/pacman.d/mirrorlist`（reflector 已装）。

---

## 三、系统服务与日志（对应 mac 的 launchctl / Console.app）

```bash
systemctl status keyd          # 看服务状态（keyd 换成任意服务名）
sudo systemctl restart keyd    # 重启服务
sudo systemctl enable --now x  # 开机自启并立即启动
journalctl -u keyd -e          # 看某服务日志（-e 跳到最后）
journalctl -b -p err           # 本次开机的所有报错 —— 排障第一入口
```

其他常用系统命令：`btop`（活动监视器 TUI，Ctrl+Shift+Esc 直接呼出）、
`mission-center`（图形版活动监视器）、`fastfetch`（`ff`，系统信息）、
`df -h` / `lsblk`（磁盘）、`ip a`（网络）。

---

## 四、终端速成（zsh，已配好 p10k + 补全 + 语法高亮）

### 你已经拥有但可能没发现的

- **灰色自动建议**：输入时出现的灰字是历史建议，按 **→** 整条接受。
- **Ctrl+R**：搜索历史命令（超高频，相当于 Spotlight 搜历史）。
- **Tab**：补全一切；命令敲错会实时标红（语法高亮插件）。
- 历史已加大到 5 万条，且多窗口共享。

### 已配好的别名（直接用）

| 别名 | 实际 | 说明 |
|---|---|---|
| `ls` / `la` / `l` | lsd | 带图标/颜色的 ls，`l` 是详细列表 |
| `cat` | bat | 带语法高亮和行号的 cat（翻页：q 退出）；`pcat` 是纯净版 |
| `tree` | lsd --tree | 目录树 |
| `v` | vim | |
| `ff` | fastfetch | |
| `icat` | kitten icat | **在终端里直接看图**（kitty 特技） |

### 行编辑快捷键（Emacs 风格，mac 终端里其实也是这套）

| 按键 | 作用 |
|---|---|
| Ctrl+A / Ctrl+E | 行首 / 行尾 |
| Ctrl+U / Ctrl+K | 删到行首 / 删到行尾 |
| Ctrl+W | 删前一个词 |
| Ctrl+L | 清屏 |
| Ctrl+C | 取消当前行 / 打断程序 |
| Ctrl+D | 退出 shell（等于 exit） |
| Ctrl+Z → `fg` | 挂起程序 → 恢复 |
| `!!` | 上一条命令（`sudo !!` 补权限神器） |
| `cd -` | 回到上一个目录 |

### 组合技

```bash
命令 | grep 关键词      # 过滤输出
命令 > 文件 / >> 文件   # 覆盖写 / 追加写
命令1 && 命令2          # 前者成功才跑后者
man 命令                # 手册（q 退出，/ 搜索）
```

---

## 五、vim 速成（EDITOR 已设为 vim）

逃生第一课：**Esc 然后 `:q!` 是"不保存退出"，`:wq` 是"保存退出"**。

### 模式

普通模式（按键=命令）↔ 插入模式（`i` 进入，Esc 返回）↔ 命令模式（`:`）。
永远搞不清在哪个模式时：多按几下 Esc 就回到普通模式。

### 普通模式高频键

| 键 | 作用 | 键 | 作用 |
|---|---|---|---|
| `i` / `a` | 光标前/后插入 | `o` / `O` | 下/上方开新行 |
| `w` / `b` | 下/上一个词 | `0` / `$` | 行首 / 行尾 |
| `gg` / `G` | 文首 / 文尾 | `42G` | 跳到 42 行 |
| `x` | 删字符 | `dd` | 删整行 |
| `yy` / `p` | 复制行 / 粘贴 | `u` / `Ctrl+R` | 撤销 / 重做 |
| `dw` / `ciw` | 删词 / 改词 | `.` | 重复上一个操作 |
| `/词` | 搜索（n 下一个） | `:%s/旧/新/g` | 全文替换 |
| `v` / `V` / `Ctrl+V` | 字符/行/块选择 | 选中后 `y`/`d` | 复制/删除 |

### 心法

vim 命令是「动词+名词」语法：`d`(删) + `w`(词) = 删词；`c`(改) + `i"`(引号内) =
改引号内内容；数字是量词：`3dd` 删三行。学会拼装，不用死记。

和系统剪贴板互通：`"+y` 复制到系统剪贴板，`"+p` 从系统剪贴板粘贴
（或直接用终端层面的 ⌘C/⌘V）。

练习：终端跑 `vimtutor`，30 分钟官方教程，值得。

---

## 六、这台机器的桌面（niri）怎么理解

niri 是**滚动平铺**合成器，和 mac 的差异最大，但心智模型其实很像 mac：

- 把每个工作区想成一条**无限宽的横向胶卷**，新窗口往右接，不重叠。
  Mod+←→ 在胶卷上移动，Mod+滚轮 上下切工作区。
- **Mod+O 就是 Mission Control**（总览），拖拽窗口、跨工作区都在这里做。
- 想要 mac 那种浮动窗口：Mod+V 把当前窗口变浮动。
- 一列放多个窗口：Mod+[ / Mod+] 把窗口并入旁边的列；Mod+W 把列变成"标签页"。
- 配置就是文本：`~/.config/niri/` 下按模块拆分，**保存即热重载**，改坏了
  `niri validate` 会告诉你哪行错。

### 桌面组件对照表

| mac 的 | 这里的 | 备注 |
|---|---|---|
| 菜单栏 | waybar（顶栏） | 配置 `~/.config/waybar/` |
| Dock | waybar 第二实例（底栏） | Mod+F2 重启两条栏 |
| Spotlight | fuzzel（⌘Space） | |
| 通知中心 | mako | |
| 动态壁纸/主题 | awww + matugen | **Mod+Q 换壁纸，全系统配色跟着变** |
| 通知中心小组件 | glass-memo（Mod+N） | 本次新写的看板 |
| 输入法 | fcitx5（Ctrl+Space 切换） | 配置工具：`fcitx5-configtool` |
| 剪贴板历史 | cliphist（Mod+B） | |
| 锁屏/挂机 | hyprlock + hypridle | Ctrl+⌘Q 手动锁 |
| U 盘自动挂载 | udiskie（托盘） | |

---

## 七、日常小抄

```bash
# 装个软件试试
yay -S 名字

# 系统更新（每周）
yay            # 等价 pacman -Syu + AUR 更新

# 出问题先看
journalctl -b -p err

# 某个键/服务/配置改完不生效？
systemctl --user list-units --failed   # 用户级服务有没有挂的
niri validate                          # 桌面配置有没有写错

# 网络代理
# clash-verge 在托盘里，浏览器和终端代理都从它走
```

## 八、遇到问题怎么查

1. **Arch Wiki 是圣经**：几乎所有问题 wiki.archlinux.org 都有条目，质量远超
   一般发行版文档。搜索词：`arch wiki + 软件名`。
2. 更新后某软件坏了：先 `journalctl -b -p err`，再搜 Arch 官网首页的 News
   （重大手动干预都会公告）。
3. 键位相关：`sudo keyd monitor` 实时看按键名（写 keyd 配置时用）。
