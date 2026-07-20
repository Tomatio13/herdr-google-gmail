#!/usr/bin/env bash
# Gmail background notification daemon for Herdr
set -uo pipefail

herdr_bin="${HERDR_BIN_PATH:-herdr}"
interval="${HERDR_GMAIL_CHECK_INTERVAL:-900}" # Default is 15 minutes (900s)
cache_dir="/tmp/herdr-google-gmail-daemon-$USER"
cache_file="$cache_dir/known_unread_ids.txt"

mkdir -p "$cache_dir"

toast() {
  local title="$1" body="${2:-}"
  if [ -n "$body" ]; then
    "$herdr_bin" notification show "$title" --body "$body" >/dev/null 2>&1 || true
  else
    "$herdr_bin" notification show "$title" >/dev/null 2>&1 || true
  fi
}

# Fetch current unread message IDs to initialize cache (prevent notification spam on boot)
init_cache() {
  gog gmail search "is:unread" --json --results-only 2>/dev/null | jq -r '.[].id' 2>/dev/null > "$cache_file" || touch "$cache_file"
}

if [ ! -f "$cache_file" ]; then
  init_cache
fi

while true; do
  sleep "$interval"

  # Fetch current unread messages
  unread_json="$(gog gmail search "is:unread" --json --results-only 2>/dev/null)" || continue
  if [ -z "$unread_json" ] || [ "$unread_json" = "null" ]; then
    # No unread mail, clear cache
    > "$cache_file"
    continue
  fi

  # Get list of current unread IDs
  current_ids="$(printf '%s' "$unread_json" | jq -r '.[].id' 2>/dev/null)" || continue

  # Find new IDs (present in current_ids but not in known_unread_ids.txt)
  new_ids=""
  while read -r id; do
    [ -z "$id" ] && continue
    if ! grep -q "^$id$" "$cache_file" 2>/dev/null; then
      new_ids+="$id "
    fi
  done <<< "$current_ids"

  # If there are new unread messages, notify
  if [ -n "$new_ids" ]; then
    # count how many new messages
    new_count=$(echo "$new_ids" | wc -w | tr -d ' ')
    if [ "$new_count" -eq 1 ]; then
      # Only one new message: show details
      new_id="${new_ids%% }"
      subject="$(printf '%s' "$unread_json" | jq -r --arg id "$new_id" '.[] | select(.id == $id) | .subject' 2>/dev/null)"
      from="$(printf '%s' "$unread_json" | jq -r --arg id "$new_id" '.[] | select(.id == $id) | .from' 2>/dev/null)"
      
      # Clean up from field (remove quotes)
      from="${from//\"/}"
      toast "Gmail新着" "差出人: $from\n件名: $subject"
    elif [ "$new_count" -gt 1 ]; then
      toast "Gmail新着" "$new_count 件の新着メールがあります"
    fi
  fi

  # Update cache with current unread IDs
  printf '%s\n' "$current_ids" > "$cache_file"
done
