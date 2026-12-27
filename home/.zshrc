# zsh — adapted from ae7er/dotfiles.

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

### Init zplug
# Guarded: upstream sourced this unconditionally. If zplug isn't installed the
# raw `source` aborts .zshrc partway through, and you land in a half-configured
# shell with no prompt and no aliases — confusing to debug.
if [[ -r /usr/share/zsh/scripts/zplug/init.zsh ]]; then
  source /usr/share/zsh/scripts/zplug/init.zsh

  ### Plugin installation
  zplug romkatv/powerlevel10k, as:theme, depth:1
  zplug "zsh-users/zsh-autosuggestions"
  zplug "zdharma-continuum/fast-syntax-highlighting"

  if ! zplug check --verbose; then
      printf "Install zsh plugins? [y/N]: "
      if read -q; then
          echo; zplug install
      fi
  fi

  ### Plugin activation
  zplug load
else
  print -P "%F{yellow}zplug not found — install it with: yay -S zplug%f"
fi

### Some variables
export PATH=$HOME/.local/bin:$HOME/.cargo/bin:$HOME/bin:/usr/local/bin:$PATH
export EDITOR="vim"
export SSH_AUTH_SOCK="/run/user/1000/ssh-agent.socket"

### History
HISTFILE=~/.zsh_history
# Upstream shipped 1000/1000. That's tiny for daily driving — a busy day of
# frontend work blows through it and you lose useful history.
HISTSIZE=50000
SAVEHIST=50000
setopt hist_ignore_all_dups hist_reduce_blanks share_history

setopt notify
unsetopt autocd beep extendedglob nomatch
zstyle :compinstall filename '~/.zshrc'
autoload -Uz compinit
compinit

### Configurations that omz has but zplug doesn't
setopt interactive_comments
set -o vi
bindkey '^[[1;5D' backward-word
bindkey '^[[1;5C' forward-word

### Aliases
# System info
alias ff="fastfetch"
alias mf="fastfetch --config ~/.config/fastfetch/mini.jsonc"
# Drop-in replacements
alias cat="bat"
alias l="lsd -lA --date relative"
alias la="lsd -la"
alias ls="lsd"
alias pcat="bat -p"
alias tree="lsd --tree --icon never"
# Shortcuts
alias b="rbonsai"
alias icat="kitten icat"
alias v="vim"

### Powerlevel10k activation
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
# Quieter look on top of it; delete this line for the old one.
source ~/.config/quickshell/desktop/editors/p10k-apple.zsh






# bun completions
[ -s "@HOME@/.bun/_bun" ] && source "@HOME@/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# Cmd 键桥（keyd）：关掉终端流控，Ctrl+S / Ctrl+Q 不再冻结终端。
# （mac 上 Cmd+S 在终端里是无操作；这里它会变成 Ctrl+S，没有流控就无害了。）
[[ -o interactive ]] && stty -ixon 2>/dev/null

# >>> grok installer >>>
export PATH="$HOME/.grok/bin:$PATH"
fpath=(~/.grok/completions/zsh $fpath)
autoload -Uz compinit && compinit -C
# <<< grok installer <<<

# 网络代理由 Clash Verge 的 TUN 模式透明托管（全局出口流量），
# 无需在此设置 http_proxy / https_proxy 等环境变量。
