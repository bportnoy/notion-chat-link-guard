import AppKit
import ChatLinkCore

let allowWindow: TimeInterval = 10
let pasteboard = NSPasteboard.general
var guardian = ClipboardGuard(allowWindow: allowWindow)
var lastSeenChange = pasteboard.changeCount

func notify(_ title: String, _ message: String) {
	let script = "display notification \(appleScriptString(message)) with title \(appleScriptString(title)) sound name \"Funk\""
	let process = Process()
	process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
	process.arguments = ["-e", script]
	do {
		try process.run()
	} catch {
		log("could not show notification: \(error)")
	}
}

func appleScriptString(_ text: String) -> String {
	"\"" + text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
}

func log(_ message: String) {
	print("\(ISO8601DateFormatter().string(from: Date())) \(message)")
	fflush(stdout)
}

func writeClipboard(_ text: String?) {
	pasteboard.clearContents()
	if let text {
		pasteboard.setString(text, forType: .string)
	}
	lastSeenChange = pasteboard.changeCount
}

func check() {
	let change = pasteboard.changeCount
	guard change != lastSeenChange else { return }
	lastSeenChange = change
	guard let text = pasteboard.string(forType: .string) else { return }

	switch guardian.handle(text, at: Date()) {
	case .leave:
		break
	case let .replace(pageUrl):
		writeClipboard(pageUrl)
		log("replaced chat link with \(pageUrl)")
		notify("Swapped chat link for page link", "Copy the chat link again within \(Int(allowWindow))s to keep it.")
	case .clear:
		writeClipboard(nil)
		log("cleared chat link")
		notify("Blocked a Notion chat link", "Copy it again within \(Int(allowWindow))s to keep it.")
	case .allowOverride:
		log("kept chat link on second copy")
	}
}

log("watching the clipboard for Notion chat links")
let timer = Timer(timeInterval: 0.25, repeats: true) { _ in check() }
RunLoop.main.add(timer, forMode: .common)
RunLoop.main.run()
