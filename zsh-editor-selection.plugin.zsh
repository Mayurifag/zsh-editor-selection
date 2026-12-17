if (( ${zle_highlight[(I)region:*]:-0} == 0 )); then
  zle_highlight+=(region:standout)
fi

_editor_selection_refresh() {
  (( $+functions[_zsh_highlight] )) && _zsh_highlight
  zle -R
}

_editor_selection_move() {
  (( REGION_ACTIVE )) || MARK=$CURSOR
  local movement=${WIDGET#select-}
  zle "${movement%-or-history}"
  REGION_ACTIVE=$(( CURSOR != MARK ))
  _editor_selection_refresh
}

_editor_selection_all() {
  MARK=0
  CURSOR=${#BUFFER}
  REGION_ACTIVE=$(( CURSOR != MARK ))
  _editor_selection_refresh
}

_editor_selection_clear() {
  REGION_ACTIVE=0
  _editor_selection_refresh
}

_editor_selection_delete() {
  if (( REGION_ACTIVE && CURSOR != MARK )); then
    if (( CURSOR > MARK )); then
      zle .exchange-point-and-mark -N
    fi
    BUFFER[CURSOR+1,MARK]=''
    MARK=$CURSOR
    _editor_selection_clear
  elif (( $# )); then
    zle "$1"
  fi
}

_editor_selection_delete_or_fallback() {
  _editor_selection_delete "${WIDGET#selection-or-}"
}

_editor_selection_insert() {
  _editor_selection_delete
  zle .self-insert
}

_editor_selection_pair() {
  _editor_selection_delete
  zle "editor-selection-original-$WIDGET"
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
  local widget
  for key widget in '^?' backspace '^H' backspace '\e[3~' delete-char '\e[3;5~' kill-word
  do
    if [[ $widget == backspace ]]; then
      widget=$(bindkey "$key")
      widget=${widget#* }
      [[ $widget == (backward-delete-char|vi-backward-delete-char|autopair-delete) ]] || continue
    fi
    zle -N "selection-or-$widget" _editor_selection_delete_or_fallback
    bindkey "$key" "selection-or-$widget"
  done
  for widget in autopair-insert autopair-close; do
    if (( $+widgets[$widget] && ! $+widgets[editor-selection-original-$widget] )); then
      zle -A "$widget" "editor-selection-original-$widget"
      zle -N "$widget" _editor_selection_pair
    fi
  done
}
