if (( ${zle_highlight[(I)region:*]:-0} == 0 )); then
  zle_highlight+=(region:standout)
fi

_editor_selection_refresh() {
  (( $+functions[_zsh_highlight] )) && _zsh_highlight
  zle -R
}

_editor_selection_move() {
  (( REGION_ACTIVE )) || MARK=$CURSOR
  REGION_ACTIVE=1
  zle "${WIDGET#select-}"
  REGION_ACTIVE=1
  _editor_selection_refresh
}

_editor_selection_all() {
  MARK=0
  CURSOR=${#BUFFER}
  REGION_ACTIVE=1
  _editor_selection_refresh
}

_editor_selection_clear() {
  REGION_ACTIVE=0
  _editor_selection_refresh
}

_editor_selection_delete() {
  if (( ! REGION_ACTIVE )); then
    zle "${WIDGET#selection-or-}"
    return
  fi
  local start=$MARK end=$CURSOR
  if (( start > end )); then
    start=$CURSOR
    end=$MARK
  fi
  BUFFER="${BUFFER[1,$start]}${BUFFER[$((end + 1)),-1]}"
  CURSOR=$start
  _editor_selection_clear
}

_editor_selection_insert() {
  (( REGION_ACTIVE )) && _editor_selection_delete
  zle .self-insert
}

zle -N self-insert _editor_selection_insert
zle -N select-current-command _editor_selection_all
zle -N clear-active-region _editor_selection_clear
bindkey '^A' select-current-command
bindkey '^[' clear-active-region

() {
  local key movement
  for key movement in \
    '\e[1;2D' backward-char \
    '\e[1;2C' forward-char \
    '\e[1;6D' backward-word \
    '\e[1;6C' forward-word \
    '\e[1;2A' up-line-or-history \
    '\e[1;2B' down-line-or-history
  do
    zle -N "select-$movement" _editor_selection_move
    bindkey "$key" "select-$movement"
  done
  for key movement in '^?' backward-delete-char '\e[3~' delete-char '\e[3;5~' kill-word
  do
    zle -N "selection-or-$movement" _editor_selection_delete
    bindkey "$key" "selection-or-$movement"
  done
}
