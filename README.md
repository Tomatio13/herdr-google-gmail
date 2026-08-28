# herdr-google-gmail

`herdr-google-gmail` is a Gmail integration plugin for [herdr](https://herdr.dev/), a terminal workspace tool. It provides a TUI panel powered by `fzf` and [gogcli](https://github.com/steipete/gogcli) (Google Workspace CLI) to browse your inbox, perform actions (mark read, open in browser, archive, trash), and run a background mail-check notification daemon.

## Features

- **TUI Inbox Browser**: Browse your inbox (top 30 messages) in `fzf`. Unread emails are highlighted with a `●` mark.
- **Auto Mark-Read**: Selecting an email (pressing Enter) automatically marks it as read. The unread state is updated instantly in the TUI when you return to the list.
- **Manual Reload**: Reload the list with `Ctrl-R`.
- **Rich Preview**: Displays formatted plain text (with preserved spacing and line breaks), sender, subject, and date in the `fzf` preview pane.
- **Email Actions**:
  - **Open in Browser**: Open the email thread in your default browser.
  - **Archive**: Archive the email thread by removing it from the inbox.
  - **Trash**: Move the email to trash.
- **Background Notification**:
  - Checks for new unread mail every 15 minutes (default) in the background and sends a popup notification via `herdr`.
  - The daemon starts automatically when you open the panel if it is not already running.

## Prerequisites

To run this plugin, the following tools must be installed and available in your `PATH`:

1. **[herdr](https://herdr.dev/)** (v0.7.0 or higher)
2. **[fzf](https://github.com/junegunn/fzf)**
3. **[jq](https://jqlang.github.io/jq/)**
4. **[gogcli (gog)](https://github.com/steipete/gogcli)**
   - After installation, authenticate with your Google account and ensure that `gog gmail messages search "label:INBOX" --max 1` works independently.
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

To open, focus, or close the Gmail panel, add the following keybinding to your `config.toml` (usually at `~/.config/herdr/config.toml`):

```toml
[[keys.command]]
key = "prefix+shift+m"
type = "plugin_action"
command = "herdr-google-gmail.open-google-gmail"
description = "Open Gmail Panel"
```

With this configuration, pressing the shortcut (e.g., `prefix` followed by `Shift+M`) opens the Gmail panel as a split pane on the right side of your active tab. If the panel is already open but unfocused, it focuses the panel; if it is currently focused, it closes the panel.

Herdr may start the panel in the invoking pane's working directory. The plugin resolves its scripts through Herdr's `HERDR_PLUGIN_ROOT` environment variable, so the keybinding also works from workspaces outside this repository.

## Customization

Set `HERDR_GMAIL_CHECK_INTERVAL` before starting Herdr to override the background sync frequency. The value must be an integer of at least `60` seconds; the default is `900` seconds.

Example (5 minutes):
```bash
export HERDR_GMAIL_CHECK_INTERVAL=300
```

## Plugin Structure

- [herdr-plugin.toml](herdr-plugin.toml): Defines the plugin metadata, panes, and actions.
- [scripts/open-google-gmail.sh](scripts/open-google-gmail.sh): Toggles the panel and starts the background notification daemon.
- [scripts/panel.sh](scripts/panel.sh): Fetches inbox messages with `gogcli` and displays them via `fzf`.
- [scripts/daemon.sh](scripts/daemon.sh): Polls Gmail and pushes new unread email notifications.
- [scripts/messages.sh](scripts/messages.sh): Selects English or Japanese notification text from the system locale.
- [scripts/html_to_text.py](scripts/html_to_text.py): Converts HTML email content into readable plain text.

## Testing

```bash
python3 -m unittest discover -s tests -v
```
