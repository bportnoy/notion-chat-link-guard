// swift-tools-version:5.9
import PackageDescription

let package = Package(
	name: "notion-chat-link-guard",
	platforms: [.macOS(.v13)],
	targets: [
		.target(name: "ChatLinkCore"),
		.executableTarget(name: "chat-link-guard", dependencies: ["ChatLinkCore"]),
		.testTarget(name: "ChatLinkCoreTests", dependencies: ["ChatLinkCore"]),
	]
)
