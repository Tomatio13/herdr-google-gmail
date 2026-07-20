#!/usr/bin/env bash
# Gmail background notification daemon for Herdr.
set -uo pipefail

herdr_bin="${HERDR_BIN_PATH:-herdr}"
interval="${HERDR_GMAIL_CHECK_INTERVAL:-900}"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"

# shellcheck source=messages.sh
if ! source "$script_dir/messages.sh"; then
	echo "herdr-google-gmail: failed to load localized messages" >&2
	exit 1
fi
herdr_gmail_load_messages

validate_interval() {
	if [[ ! "$interval" =~ ^[0-9]+$ ]] || [ "$interval" -lt 60 ]; then
		echo "herdr-google-gmail: HERDR_GMAIL_CHECK_INTERVAL must be an integer of at least 60 seconds" >&2
		exit 1
	fi
}

need() {
	command -v "$1" >/dev/null 2>&1 && return 0
	echo "herdr-google-gmail: missing dependency: $1" >&2
	exit 1
}

wait_interval() {
	sleep "$interval" || {
		echo "herdr-google-gmail: failed to wait for the next check" >&2
		exit 1
	}
}

validate_interval
need gog
need jq

umask 077
state_dir="${HERDR_PLUGIN_STATE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/herdr-google-gmail}"
cache_file="$state_dir/known_unread_ids.txt"

mkdir -p "$state_dir" || {
	echo "herdr-google-gmail: failed to create state directory: $state_dir" >&2
	exit 1
}
chmod 700 "$state_dir" || {
	echo "herdr-google-gmail: failed to secure state directory: $state_dir" >&2
	exit 1
}

toast() {
	local title="$1" body="${2:-}"
	if [ -n "$body" ]; then
		"$herdr_bin" notification show "$title" --body "$body" >/dev/null 2>&1 || true
	else
		"$herdr_bin" notification show "$title" >/dev/null 2>&1 || true
	fi
}

fetch_unread() {
	gog gmail messages search "is:unread" --json --results-only 2>/dev/null
}

extract_ids() {
	jq -r '
    if type == "array" then
      .[] | .id | select(type == "string" and length > 0)
    else
      error("expected an array")
    end
  '
}

write_cache() {
	local ids="$1" temp_file
	temp_file="$(mktemp "$state_dir/.known_unread_ids.XXXXXX")" || return 1
	if ! printf '%s\n' "$ids" >"$temp_file"; then
		rm -f "$temp_file"
		return 1
	fi
	mv -f "$temp_file" "$cache_file"
}

init_cache() {
	local unread_json current_ids
	unread_json="$(fetch_unread)" || return 1
	current_ids="$(printf '%s' "$unread_json" | extract_ids)" || return 1
	write_cache "$current_ids"
}

# Do not consider initialization complete until Gmail returns a valid baseline.
while [ ! -f "$cache_file" ]; do
	if init_cache; then
		break
	fi
	wait_interval
done

while true; do
	wait_interval

	unread_json="$(fetch_unread)" || continue
	current_ids="$(printf '%s' "$unread_json" | extract_ids)" || continue

	new_count=0
	new_id=""
	while IFS= read -r id; do
		[ -z "$id" ] && continue
		if ! grep -Fqx -- "$id" "$cache_file" 2>/dev/null; then
			new_count=$((new_count + 1))
			[ "$new_count" -eq 1 ] && new_id="$id"
		fi
	done <<<"$current_ids"

	if [ "$new_count" -eq 1 ]; then
		subject="$(printf '%s' "$unread_json" | jq -r --arg id "$new_id" --arg fallback "$message_no_subject" '.[] | select(.id == $id) | (.subject // $fallback)' 2>/dev/null)"
		from="$(printf '%s' "$unread_json" | jq -r --arg id "$new_id" --arg fallback "$message_unknown_sender" '.[] | select(.id == $id) | (.from // $fallback)' 2>/dev/null)"
		from="${from//\"/}"
		printf -v body "$message_single_format" "$from" "$subject"
		toast "$message_notification_title" "$body"
	elif [ "$new_count" -gt 1 ]; then
		printf -v body "$message_multiple_format" "$new_count"
		toast "$message_notification_title" "$body"
	fi

	write_cache "$current_ids" || true
done
