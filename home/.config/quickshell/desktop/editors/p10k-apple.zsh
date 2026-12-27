# A quiet prompt on top of ~/.p10k.zsh: no coloured blocks, just text.
#   ~/my-blog  main ~4  ❯
() {
  emulate -L zsh
  local name
  for name in ${(k)parameters[(I)POWERLEVEL9K_*_BACKGROUND]}; do typeset -g $name=; done
  typeset -g POWERLEVEL9K_BACKGROUND=
  typeset -g POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(dir vcs prompt_char)
  typeset -g POWERLEVEL9K_{LEFT,RIGHT}_SEGMENT_SEPARATOR= POWERLEVEL9K_{LEFT,RIGHT}_SUBSEGMENT_SEPARATOR=' '
  typeset -g POWERLEVEL9K_{LEFT,RIGHT}_{LEFT,RIGHT}_WHITESPACE=
  typeset -g POWERLEVEL9K_{LEFT,RIGHT}_PROMPT_{FIRST_SEGMENT_START,LAST_SEGMENT_END}_SYMBOL=
  typeset -g POWERLEVEL9K_EMPTY_LINE_LEFT_PROMPT_LAST_SEGMENT_END_SYMBOL=

  # Terminal colours, so that it suits both the glass and a light editor.
  typeset -g POWERLEVEL9K_DIR_{,SHORTENED_,ANCHOR_}FOREGROUND=4
  typeset -g POWERLEVEL9K_DIR_VISUAL_IDENTIFIER_EXPANSION=
  typeset -g POWERLEVEL9K_PROMPT_CHAR_OK_{VIINS,VICMD,VIVIS,VIOWR}_FOREGROUND=5
  typeset -g POWERLEVEL9K_PROMPT_CHAR_ERROR_{VIINS,VICMD,VIVIS,VIOWR}_FOREGROUND=1
  typeset -g POWERLEVEL9K_STATUS_ERROR{,_SIGNAL,_PIPE}_FOREGROUND=1
  typeset -g POWERLEVEL9K_COMMAND_EXECUTION_TIME_FOREGROUND=8

  function my_git_formatter() {
    emulate -L zsh
    if [[ -n $P9K_CONTENT ]]; then typeset -g my_git_format=$P9K_CONTENT; return; fi
    local out where=${VCS_STATUS_LOCAL_BRANCH:-${VCS_STATUS_TAG:-${VCS_STATUS_COMMIT[1,8]}}}
    (( $#where > 32 )) && where[13,-13]=…
    out=$'%8F\uF126 '"%2F${where//\%/%%}"
    (( VCS_STATUS_COMMITS_BEHIND )) && out+=" %6F⇣$VCS_STATUS_COMMITS_BEHIND"
    (( VCS_STATUS_COMMITS_AHEAD )) && out+=" %6F⇡$VCS_STATUS_COMMITS_AHEAD"
    (( VCS_STATUS_STASHES )) && out+=" %8F*$VCS_STATUS_STASHES"
    [[ -n $VCS_STATUS_ACTION ]] && out+=" %1F$VCS_STATUS_ACTION"
    (( VCS_STATUS_NUM_CONFLICTED )) && out+=" %1F!$VCS_STATUS_NUM_CONFLICTED"
    (( VCS_STATUS_NUM_STAGED )) && out+=" %2F+$VCS_STATUS_NUM_STAGED"
    (( VCS_STATUS_NUM_UNSTAGED )) && out+=" %3F~$VCS_STATUS_NUM_UNSTAGED"
    (( VCS_STATUS_NUM_UNTRACKED )) && out+=" %8F?$VCS_STATUS_NUM_UNTRACKED"
    typeset -g my_git_format=$out
  }
  functions -M my_git_formatter 2>/dev/null
  typeset -g POWERLEVEL9K_VCS_VISUAL_IDENTIFIER_EXPANSION=
  (( ! $+functions[p10k] )) || p10k reload
}
