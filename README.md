# chat-link-guard

Stop sending people Notion AI chat links when you mean to send a page.

You copy a link from the address bar while a page is open beside your Notion AI
chat. You get the chat URL, not the page URL. You paste it into Slack, and the
other person sees "can't access this page". chat-link-guard is a small macOS
background tool that catches this on the clipboard, before you paste.

> [!TIP]
> **In the Notion desktop app, press <kbd>Cmd</kbd>+<kbd>L</kbd> to copy a link.**
> When a page is open beside a chat, <kbd>Cmd</kbd>+<kbd>L</kbd> copies the
> page link, not the chat link. In a browser, <kbd>Cmd</kbd>+<kbd>L</kbd>
> selects the address bar instead, and copying from there gives you the chat
> link.
>
> chat-link-guard catches the times you copy from the address bar, or forget
> to use <kbd>Cmd</kbd>+<kbd>L</kbd>.

## What it does

| You copy | You paste |
| --- | --- |
| A chat link with a page open beside it<br>`https://www.notion.so/chat?t=…&p=1a2b…` | The page link<br>`https://www.notion.so/p/1a2b…` |
| A chat link with no page<br>`https://www.notion.so/chat?t=…` | Nothing. The clipboard is cleared. |
| The same chat link again within 10 seconds | The chat link, unchanged |
| Anything else | Exactly what you copied |

You get a notification each time it changes the clipboard.

**To share a chat link on purpose,** copy it twice. The second copy within 10
seconds goes through.

Details:

- It works for every Notion host: `notion.so`, `notion.com`, and their
  subdomains, such as `www.notion.so` and `app.notion.com`.
- It keeps a `#block` anchor, so a link to a block in the page still scrolls
  to that block.
- It acts only when the clipboard holds one URL and nothing else. A chat link
  inside a longer message is left alone.
- It reads only the plain text on the clipboard. It sends nothing over the
  network.

## Requirements

- macOS 13 (Ventura) or later
- Swift 5.9 or later, from Xcode or the Command Line Tools. To check, run
  `swift --version`. To install the Command Line Tools, run
  `xcode-select --install`.

## Install

Clone the repository and run the install script:

```bash
git clone https://github.com/bportnoy/notion-chat-link-guard.git
```

```bash
cd notion-chat-link-guard && ./install.sh
```

The script does these steps:

1. Builds the tool from source.
2. Copies the binary to `~/.local/bin/chat-link-guard`.
3. Adds a LaunchAgent at
   `~/Library/LaunchAgents/com.bportnoy.chat-link-guard.plist`, so the tool
   starts when you log in and restarts if it stops.
4. Starts the tool.

You do not need `sudo`.

### Allow notifications

The tool shows notifications through AppleScript, so macOS lists them under
**Script Editor**. If you see no notification the first time a link is
changed, open **System Settings → Notifications → Script Editor** and turn on
**Allow notifications**.

The tool works without notifications. You just don't get told when it acts.

## Try it

Copy this line:

```text
https://www.notion.so/chat?t=abc&p=0123456789abcdef0123456789abcdef
```

Paste it anywhere. You get `https://www.notion.so/p/0123456789abcdef0123456789abcdef`.

## Check that it is running

```bash
launchctl print gui/$(id -u)/com.bportnoy.chat-link-guard | grep "state ="
```

You see `state = running`. Each change it makes goes in the log:

```bash
tail -f ~/Library/Logs/chat-link-guard.log
```

## Update

```bash
git pull && ./install.sh
```

The install script stops the old version before it starts the new one.

## Uninstall

```bash
./uninstall.sh
```

This stops the tool and removes the binary and the LaunchAgent. It leaves the
log at `~/Library/Logs/chat-link-guard.log`.

## How it works

The tool checks the macOS clipboard four times a second. When the clipboard
changes, it reads the plain text. If the text is one `https` URL on a Notion
host with a path of `/chat` or `/chat/…`, it is a chat link.

Notion puts the ID of the page open beside the chat in the `p` query
parameter. If `p` holds a valid page ID, the tool writes
`https://<host>/p/<pageId>` to the clipboard. If not, it clears the clipboard.

The tool remembers the last chat link it stopped. If you copy that same link
again within 10 seconds, it lets it through.

The code is in two parts:

- `Sources/ChatLinkCore`: the rules for which links to change, and the
  copy-twice override. These have unit tests.
- `Sources/chat-link-guard`: the background process that watches the
  clipboard and shows notifications.

## Develop

```bash
swift test
```

To run the tool in the foreground, stop the installed copy first:

```bash
./uninstall.sh && swift run chat-link-guard
```

Press Ctrl-C to stop it. Run `./install.sh` to install it again.
