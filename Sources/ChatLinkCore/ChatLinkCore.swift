import Foundation

public enum Verdict: Equatable {
	case ignore
	case rewrite(String)
	case block
}

public enum Action: Equatable {
	case leave
	case replace(String)
	case clear
	case allowOverride
}

/// Looks at clipboard text that is exactly one Notion chat URL. A chat URL
/// with a page open beside it (`p=<pageId>`) becomes that page's URL;
/// any other chat URL is blocked.
public func classify(_ clipboard: String) -> Verdict {
	let text = clipboard.trimmingCharacters(in: .whitespacesAndNewlines)
	guard
		!text.contains(where: \.isWhitespace),
		let components = URLComponents(string: text),
		components.scheme == "https",
		let host = components.host?.lowercased(),
		isNotionHost(host),
		isChatPath(components.path)
	else {
		return .ignore
	}

	let pageParam = components.queryItems?.first(where: { $0.name == "p" })?.value
	guard let pageId = pageParam.flatMap(normalizedPageId) else {
		return .block
	}

	var pageUrl = "https://\(host)/p/\(pageId)"
	if let fragment = components.fragment, !fragment.isEmpty {
		pageUrl += "#\(fragment)"
	}
	return .rewrite(pageUrl)
}

/// Copying the same chat link again within `allowWindow` seconds keeps it,
/// for the times a chat link is what you mean to share.
public struct ClipboardGuard {
	private let allowWindow: TimeInterval
	private var lastStopped: (text: String, at: Date)?

	public init(allowWindow: TimeInterval = 10) {
		self.allowWindow = allowWindow
	}

	public mutating func handle(_ text: String, at now: Date) -> Action {
		let verdict = classify(text)
		if verdict == .ignore {
			return .leave
		}

		if let last = lastStopped, last.text == text, now.timeIntervalSince(last.at) <= allowWindow {
			lastStopped = nil
			return .allowOverride
		}

		lastStopped = (text, now)
		switch verdict {
		case let .rewrite(pageUrl):
			return .replace(pageUrl)
		case .block, .ignore:
			return .clear
		}
	}
}

private func isNotionHost(_ host: String) -> Bool {
	["notion.so", "notion.com"].contains { host == $0 || host.hasSuffix(".\($0)") }
}

private func isChatPath(_ path: String) -> Bool {
	path == "/chat" || path == "/chat/" || path.hasPrefix("/chat/")
}

private func normalizedPageId(_ raw: String) -> String? {
	let id = raw.replacingOccurrences(of: "-", with: "").lowercased()
	guard id.count == 32, id.allSatisfy(\.isHexDigit) else {
		return nil
	}
	return id
}
