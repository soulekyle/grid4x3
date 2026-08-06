# Optional Bash prompt integration for grid4x3 completion markers.
# Source this file from an interactive ~/.bashrc after installing grid4x3.

_grid4x3_prompt_complete() {
  local command_status=$?
  local current_histcmd="${HISTCMD:-0}"
  local notification_state="done"
  local tmux_socket

  if [ "$command_status" -ne 0 ]; then
    notification_state="failed"
  fi

  if [ "${_grid4x3_prompt_initialized:-0}" -eq 1 ] &&
     [ "$current_histcmd" != "${_grid4x3_last_histcmd:-}" ] &&
     [ -n "${TMUX_PANE:-}" ] &&
     [ -x "$HOME/.local/bin/tmux-pane-bell" ]; then
    tmux_socket="${TMUX%%,*}"
    if [ -n "$tmux_socket" ]; then
      "$HOME/.local/bin/tmux-pane-bell" \
        mark \
        "$tmux_socket" \
        "$TMUX_PANE" \
        "$notification_state" \
        0
    fi
  fi

  _grid4x3_prompt_initialized=1
  _grid4x3_last_histcmd="$current_histcmd"
  return "$command_status"
}

case ";${PROMPT_COMMAND:-};" in
  *";_grid4x3_prompt_complete;"*) ;;
  ";;") PROMPT_COMMAND="_grid4x3_prompt_complete" ;;
  *) PROMPT_COMMAND="_grid4x3_prompt_complete;$PROMPT_COMMAND" ;;
esac
