#!/usr/bin/env bash
# TUI Gmail browser panel for Herdr, powered by gogcli & fzf.
set -uo pipefail

# Support common tool paths.
export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin:$PATH"

herdr_bin="${HERDR_BIN_PATH:-herdr}"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/herdr-google-gmail.XXXXXX")" || exit 1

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

# Internal routing for fzf previews.
if [ "${1:-}" = "preview" ]; then
	id="${2:-}"
	[ -n "$id" ] || {
		echo "Missing email ID."
		exit 1
	}
	gog gmail get "$id" 2>/dev/null | python3 "$script_dir/html_to_text.py" 2>/dev/null || echo "Failed to load email details."
	exit 0
fi

act_on_email() {
	local id="$1" thread_id="$2" subject="$3" choice url preview_command
	printf -v preview_command 'bash %q preview %q' "$0" "$id"

	while true; do
		choice="$(printf '%s\n' "Open in Browser" "Archive" "Trash" "Back" |
			fzf --reverse --height=100% --prompt="$subject > " \
				--header="Email Actions" \
				--preview "$preview_command" \
				--preview-window=down:75%:wrap:noborder)"

		case "$choice" in
		"Open in Browser")
			url="$(gog gmail url "$thread_id" --plain 2>/dev/null | cut -f2)"
			if [ -n "$url" ]; then
				open_url "$url" && toast "Gmail" "Opened email in browser"
			else
				toast "Gmail" "Failed to get email URL"
			fi
			;;
		"Archive")
			toast "Gmail" "Archiving email..."
			if gog gmail archive "$thread_id" --thread --no-input >/dev/null 2>&1; then
				toast "Gmail" "Archived email"
				return
			else
				toast "Gmail" "Failed to archive email"
			fi
			;;
		"Trash")
			toast "Gmail" "Trashing email..."
			if gog gmail trash "$id" --no-input >/dev/null 2>&1; then
				toast "Gmail" "Moved to trash"
				return
			else
				toast "Gmail" "Failed to trash email"
			fi
			;;
		"Back" | "") return ;;
		esac
	done
}

browse_gmail() {
	local preview_command
	printf -v preview_command 'bash %q preview {1}' "$0"

	while true; do
		toast "Gmail" "Fetching inbox messages..."

		local emails_json
		emails_json="$(gog gmail messages search "label:INBOX" --max 30 --json --results-only 2>/dev/null)" || {
			toast "Gmail" "Failed to fetch messages"
			return
		}

		if ! printf '%s' "$emails_json" | jq -e 'type == "array"' >/dev/null 2>&1; then
			toast "Gmail" "Received an invalid response"
			return
		fi

		local list_lines
		if [ "$(printf '%s' "$emails_json" | jq 'length')" -eq 0 ]; then
			list_lines=$'\t\tNo messages in INBOX'
		elif ! list_lines="$(printf '%s' "$emails_json" | jq -r '
      .[] | [
        (.id // ""),
        (.threadId // ""),
        (if ((.labels // .labelIds // []) | index("UNREAD")) != null then "\u001b[33m●\u001b[0m" else " " end),
        (.date // ""),
        ((.from // "") | gsub("\""; "") | .[0:35]),
        (.subject // "(no subject)")
      ] | @tsv
    ')"; then
			toast "Gmail" "Failed to format messages"
			return
		fi

		rm -f "$TMP_DIR/action"

		local sel
		sel="$(printf '%s\n' "$list_lines" |
			fzf --ansi --reverse --height=100% --prompt="Select Email > " \
				--header="Gmail Inbox (ctrl-r: reload)  ●=Unread" \
				--delimiter=$'\t' --with-nth=3.. \
				--bind "ctrl-r:execute(echo RELOAD > \"$TMP_DIR/action\")+abort" \
				--preview "$preview_command" \
				--preview-window=down:75%:wrap:noborder)"

		if [ -f "$TMP_DIR/action" ]; then
			local action
			action="$(<"$TMP_DIR/action")"
			rm -f "$TMP_DIR/action"
			if [ "$action" = "RELOAD" ]; then
				continue
			fi
		fi

		[ -z "$sel" ] && return
		[ "$sel" = $'\t\tNo messages in INBOX' ] && continue

		local sel_id sel_thread_id sel_subject remainder
		sel_id="${sel%%$'\t'*}"
		remainder="${sel#*$'\t'}"
		sel_thread_id="${remainder%%$'\t'*}"

		if [ -z "$sel_id" ] || [ -z "$sel_thread_id" ]; then
			toast "Gmail" "Selected email has invalid IDs"
			continue
		fi

		sel_subject="$(printf '%s' "$emails_json" | jq -r --arg id "$sel_id" '
      .[] | select(.id == $id) | (.subject // "(no subject)")
    ' 2>/dev/null)"

		if ! gog gmail mark-read "$sel_id" --no-input >/dev/null 2>&1; then
			toast "Gmail" "Failed to mark email as read"
		fi

		act_on_email "$sel_id" "$sel_thread_id" "$sel_subject"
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
