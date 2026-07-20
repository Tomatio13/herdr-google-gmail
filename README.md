# herdr-google-gmail

`herdr-google-gmail` is a Gmail integration plugin for [herdr](https://herdr.dev/), a terminal workspace tool. It provides a TUI panel powered by `fzf` and [gogcli](https://github.com/ogulcancelik/gogcli) (Google Workspace CLI) to browse your inbox, perform actions (mark read, open in browser, trash), and run a background mail-check notification daemon.

## Features

- **TUI Inbox Browser**: Browse your inbox (top 30 messages) in `fzf`. Unread emails are highlighted with a `●` mark.
- **Auto Mark-Read**: Selecting an email (pressing Enter) automatically marks it as read. The unread state is updated instantly in the TUI when you return to the list.
- **Manual Reload**: Reload the list with `Ctrl-R`.
- **Rich Preview**: Displays formatted plain text (with preserved spacing and line breaks), sender, subject, and date in the `fzf` preview pane.
- **Email Actions**:
  - **Open in Browser**: Open the email thread in your default browser.
  - **Trash**: Move the email to trash.
- **Background Notification**:
  - Checks for new unread mail every 15 minutes (default) in the background and sends a popup notification via `herdr`.
  - The daemon starts automatically when you open the panel if it is not already running.

## Prerequisites

To run this plugin, the following tools must be installed and available in your `PATH`:

1. **[herdr](https://herdr.dev/)** (v0.7.0 or higher)
2. **[fzf](https://github.com/junegunn/fzf)**
3. **[jq](https://jqlang.github.io/jq/)**
4. **[gogcli (gog)](https://github.com/ogulcancelik/gogcli)**
   - After installation, authenticate with your Google account (e.g., via `gog login`) and ensure that the command `gog calendar events` works independently.
5. **Python 3** (used for formatting HTML emails to readable plain text)

## Installation

### Installing from GitHub

```bash
herdr plugin install Tomatio13/herdr-google-gmail
```

### Local Development / Linking

Clone the repository and link it to your local `herdr` installation:

```bash
git clone https://github.com/Tomatio13/herdr-google-gmail.git
cd herdr-google-gmail
chmod +x scripts/*.sh scripts/*.py
herdr plugin link $(pwd)
```

## Configuration

To easily toggle (open, focus/zoom, close) the Gmail panel, add the following keybinding to your `config.toml` (usually at `~/.config/herdr/config.toml`):

```toml
[[keys.command]]
key = "prefix+shift+m"
type = "shell"
command = "herdr plugin action invoke open-google-gmail --plugin herdr-google-gmail"
description = "Open Gmail Panel"
```

With this configuration, pressing the shortcut (e.g., `prefix` followed by `Shift+M`) will open the Gmail panel as a split pane on the right side of your active tab. If the panel is already open but unfocused, it toggles focus/zoom; if it is currently focused, it closes the panel.

## Customization

Set `HERDR_GMAIL_CHECK_INTERVAL` (in seconds) to override the background sync frequency (default: `900` seconds).

Example (5 minutes):
```bash
export HERDR_GMAIL_CHECK_INTERVAL=300
```

## Plugin Structure

- [herdr-plugin.toml](file:///home/masato/Workspace/herdr-google-gmail/herdr-plugin.toml): Defines the plugin metadata, panes, and actions.
- [scripts/open-google-gmail.sh](file:///home/masato/Workspace/herdr-google-gmail/scripts/open-google-gmail.sh): Shell script to toggle the panel (open, zoom, close) and spawn the background notification daemon.
- [scripts/panel.sh](file:///home/masato/Workspace/herdr-google-gmail/scripts/panel.sh): The core TUI application that fetches inbox messages using `gogcli` and displays them via `fzf`.
- [scripts/daemon.sh](file:///home/masato/Workspace/herdr-google-gmail/scripts/daemon.sh): Background daemon script that periodically polls Gmail and pushes new unread email notifications.
- [scripts/html_to_text.py](file:///home/masato/Workspace/herdr-google-gmail/scripts/html_to_text.py): Python utility script to strip HTML tags from emails while keeping spacing and line breaks clean.
