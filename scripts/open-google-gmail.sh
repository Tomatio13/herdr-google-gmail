#!/usr/bin/env bash
# Toggle the Gmail panel in a split pane:
# - OPEN if absent in the focused tab
# - FOCUS (zoom on/off) if present but unfocused
# - CLOSE if it is the focused pane
set -uo pipefail

herdr_bin="${HERDR_BIN_PATH:-herdr}"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
panel="$script_dir/panel.sh"
daemon_script="$script_dir/daemon.sh"

# Launch background mail check daemon if not running
if ! pgrep -f "$daemon_script" >/dev/null 2>&1; then
  nohup bash "$daemon_script" >/dev/null 2>&1 &
fi

# Root the panel at the invoking pane's directory, not the plugin install dir.
target_cwd() {
  local cwd=""
  if command -v jq >/dev/null 2>&1; then
    cwd="$(printf '%s' "${HERDR_PLUGIN_CONTEXT_JSON:-}" | jq -r '
      (.focused_pane_cwd // .workspace_cwd // .cwd // "")' 2>/dev/null)" || cwd=""
    if [ -z "$cwd" ]; then
      cwd="$("$herdr_bin" pane list 2>/dev/null | jq -r '
        [.result.panes[]? | select(.focused == true)][0].cwd // ""' 2>/dev/null)" || cwd=""
    fi
  fi
  [ -d "$cwd" ] || cwd="$HOME"
  printf '%s' "$cwd"
}

open_pane() {
  exec "$herdr_bin" plugin pane open \
    --plugin herdr-google-gmail --entrypoint google-gmail \
    --placement split --direction right --focus \
    --cwd "$(target_cwd)" \
    --env "HERDR_GOOGLE_GMAIL_PANEL=$panel"
}

command -v jq >/dev/null 2>&1 || open_pane
panes="$("$herdr_bin" pane list 2>/dev/null)" || open_pane
[ -n "$panes" ] || open_pane

decision="$(printf '%s' "$panes" | jq -r '
  def safe: type == "string" and length > 0 and (test("^[A-Za-z0-9_:.][A-Za-z0-9_:.-]*$"));
  (.result.panes // []) as $panes
  | ($panes | map(select(.focused == true)) | first) as $focused
  | if $focused == null then "OPEN"
    else
      ($panes | map(select(.label == "google-gmail" and .tab_id == $focused.tab_id)) | first) as $gog
      | if $gog == null or (($gog.pane_id // "") | safe | not) then "OPEN"
        elif $gog.pane_id == $focused.pane_id then "CLOSE \($gog.pane_id)"
        else "FOCUS \($gog.pane_id)"
        end
    end' 2>/dev/null)" || decision="OPEN"

case "$decision" in
  "FOCUS "*)
    pid="${decision#FOCUS }"
    "$herdr_bin" pane zoom "$pid" --on >/dev/null 2>&1 || true
    exec "$herdr_bin" pane zoom "$pid" --off
    ;;
  "CLOSE "*)
    pid="${decision#CLOSE }"
    exec "$herdr_bin" pane close "$pid"
    ;;
  *)
    open_pane
    ;;
esac
