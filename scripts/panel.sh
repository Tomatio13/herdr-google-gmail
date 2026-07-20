#!/usr/bin/env bash
# TUI Gmail browser panel for Herdr, powered by gogcli & fzf.
set -uo pipefail

# Support common tool paths
export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin:$PATH"

herdr_bin="${HERDR_BIN_PATH:-herdr}"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
TMP_DIR="/tmp/herdr-google-gmail-$$"
mkdir -p "$TMP_DIR"

cleanup() {
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

need() {
  command -v "$1" >/dev/null 2>&1 && return 0
  echo "herdr-google-gmail: missing dependency: $1" >&2
  read -r -p "Press enter to close this pane..." _ || true
  exit 1
}
need jq
need fzf
need gog
need python3

toast() {
  local title="$1" body="${2:-}"
  if [ -n "$body" ]; then
    "$herdr_bin" notification show "$title" --body "$body" >/dev/null 2>&1 || true
  else
    "$herdr_bin" notification show "$title" >/dev/null 2>&1 || true
  fi
}

open_url() {
  local url="$1"
  if command -v open >/dev/null 2>&1; then
    open "$url" >/dev/null 2>&1
  elif command -v xdg-open >/dev/null 2>&1; then
    xdg-open "$url" >/dev/null 2>&1
  else
    return 1
  fi
}

# --- internal routing for fzf previews ---
if [ "${1:-}" = "preview" ]; then
  id="$2"
  # Format HTML to clean readable spacing text using python
  gog gmail get "$id" 2>/dev/null | python3 "$script_dir/html_to_text.py" 2>/dev/null || echo "Failed to load email details."
  exit 0
fi

act_on_email() {
  local id="$1" subject="$2" from="$3" choice url
  
  while true; do
    choice="$(printf '%s\n' "Open in Browser" "Trash" "Back" | \
      fzf --reverse --height=100% --prompt="$subject > " \
        --header="Email Actions" \
        --preview "bash $0 preview $id" \
        --preview-window=down:75%:wrap:noborder)"
    
    case "$choice" in
      "Open in Browser")
        url="$(gog gmail url "$id" 2>/dev/null | cut -f2)"
        if [ -n "$url" ]; then
          open_url "$url" && toast "Gmail" "Opened email in browser"
        else
          toast "Gmail" "Failed to get email URL"
        fi
        ;;
      "Trash")
        toast "Gmail" "Trashing email..."
        if gog gmail trash "$id" >/dev/null 2>&1; then
          toast "Gmail" "Moved to trash"
          return
        else
          toast "Gmail" "Failed to trash email"
        fi
        ;;
      "Back"|"") return ;;
    esac
  done
}

browse_gmail() {
  while true; do
    toast "Gmail" "Fetching inbox messages..."
    
    # Fetch top 30 messages in inbox
    local emails_json
    emails_json="$(gog gmail search "label:INBOX" --max 30 --json --results-only 2>/dev/null)" || { toast "Gmail" "Failed to fetch messages"; return; }
    
    local list_lines=""
    if [ -z "$emails_json" ] || [ "$emails_json" = "null" ] || [ "$(printf '%s' "$emails_json" | jq '. | length')" -eq 0 ]; then
      list_lines="No messages in INBOX"
    else
      # Format list lines: ID \t (● if unread) \t Date \t From \t Subject
      list_lines="$(printf '%s' "$emails_json" | jq -r '
        .[] | [
          .id,
          (if .labels | contains(["UNREAD"]) then "\u001b[33m●\u001b[0m" else " " end),
          .date,
          (.from | gsub("\""; "") | .[0:35]),
          .subject
        ] | @tsv
      ' | column -t -s $'\t')"
    fi

    # Reset temp action
    rm -f "$TMP_DIR/action"

    local sel
    sel="$(printf "%s\n" "$list_lines" | \
      fzf --ansi --reverse --height=100% --prompt="Select Email > " \
        --header="Gmail Inbox (ctrl-r: reload)  ●=Unread" \
        --with-nth=2.. \
        --bind "ctrl-r:execute(echo RELOAD > \"$TMP_DIR/action\")+abort" \
        --preview "bash $0 preview {1}" \
        --preview-window=down:75%:wrap:noborder)"

    # Handle manual reload
    if [ -f "$TMP_DIR/action" ]; then
      local action
      action="$(cat "$TMP_DIR/action")"
      rm -f "$TMP_DIR/action"
      if [ "$action" = "RELOAD" ]; then
        continue
      fi
    fi

    [ -z "$sel" ] && return
    [ "$sel" = "No messages in INBOX" ] && continue

    # Parse selected email ID (first column in the output line)
    local sel_id sel_from sel_subject
    sel_id="$(echo "$sel" | awk '{print $1}')"
    
    # Extract metadata from JSON list using the ID
    sel_subject="$(printf '%s' "$emails_json" | jq -r --arg id "$sel_id" '.[] | select(.id == $id) | .subject' 2>/dev/null)"
    sel_from="$(printf '%s' "$emails_json" | jq -r --arg id "$sel_id" '.[] | select(.id == $id) | .from' 2>/dev/null)"

    # Automatically mark as read when selecting/displaying the email
    gog gmail mark-read "$sel_id" >/dev/null 2>&1 &

    act_on_email "$sel_id" "$sel_subject" "$sel_from"

    # Always reload list after viewing to reflect read state changes
    continue
  done
}

close_self() {
  local pid
  pid="$("$herdr_bin" pane current 2>/dev/null | jq -r '.result.pane.pane_id // empty' 2>/dev/null)"
  if [ -n "$pid" ]; then
    exec "$herdr_bin" pane close "$pid"
  fi
  exit 0
}

browse_gmail
close_self
