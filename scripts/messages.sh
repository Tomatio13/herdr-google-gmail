#!/usr/bin/env bash

herdr_gmail_load_messages() {
	local locale="${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}"

	case "$locale" in
	ja | ja_*)
		message_notification_title="Gmail新着"
		message_unknown_sender="(差出人不明)"
		message_no_subject="(件名なし)"
		message_single_format='差出人: %s\n件名: %s'
		message_multiple_format='%d 件の新着メールがあります'
		;;
	*)
		message_notification_title="New Gmail message"
		message_unknown_sender="(unknown sender)"
		message_no_subject="(no subject)"
		message_single_format='From: %s\nSubject: %s'
		message_multiple_format='%d new Gmail messages'
		;;
	esac
}
