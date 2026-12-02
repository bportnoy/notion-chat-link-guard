import ChatLinkCore
import XCTest

final class ClassifyTests: XCTestCase {
	func testChatLinkWithOpenPageBecomesPageLink() {
		XCTAssertEqual(
			classify("https://app.dev.notion.com/chat?pvs=25&pm=s&t=aaaa0000aaaa0000aaaa0000aaaa0001&p=bbbb1111bbbb1111bbbb1111bbbb0001"),
			.rewrite("https://app.dev.notion.com/p/bbbb1111bbbb1111bbbb1111bbbb0001")
		)
	}

	func testPageLinkKeepsTheBlockAnchor() {
		XCTAssertEqual(
			classify("https://app.dev.notion.com/chat?pvs=185&pm=s&t=aaaa0000aaaa0000aaaa0000aaaa0002&p=bbbb1111bbbb1111bbbb1111bbbb0002#cccc2222cccc2222cccc2222cccc0001"),
			.rewrite("https://app.dev.notion.com/p/bbbb1111bbbb1111bbbb1111bbbb0002#cccc2222cccc2222cccc2222cccc0001")
		)
	}

	func testDashedPageIdIsAccepted() {
		XCTAssertEqual(
			classify("https://www.notion.so/chat?t=abc&p=bbbb1111-bbbb-1111-bbbb-1111bbbb0003"),
			.rewrite("https://www.notion.so/p/bbbb1111bbbb1111bbbb1111bbbb0003")
		)
	}

	func testChatLinkWithoutPageIsBlocked() {
		XCTAssertEqual(classify("https://app.notion.com/chat?t=aaaa0000aaaa0000aaaa0000aaaa0003"), .block)
		XCTAssertEqual(classify("https://www.notion.so/chat/aaaa0000aaaa0000aaaa0000aaaa0003"), .block)
		XCTAssertEqual(classify("https://dev.notion.so/chat"), .block)
	}

	func testChatLinkWithInvalidPageIdIsBlocked() {
		XCTAssertEqual(classify("https://www.notion.so/chat?t=abc&p=not-a-page"), .block)
	}

	func testSurroundingWhitespaceIsIgnored() {
		XCTAssertEqual(classify("  https://dev.notion.so/chat?t=abc\n"), .block)
	}

	func testOtherTextIsLeftAlone() {
		XCTAssertEqual(classify("https://app.dev.notion.com/p/notion/Team-notes-bbbb1111bbbb1111bbbb1111bbbb0001?source=copy_link"), .ignore)
		XCTAssertEqual(classify("https://example.com/chat?p=bbbb1111bbbb1111bbbb1111bbbb0001"), .ignore)
		XCTAssertEqual(classify("https://notnotion.so/chat?t=abc"), .ignore)
		XCTAssertEqual(classify("https://www.notion.so/chatgptauthcallback"), .ignore)
		XCTAssertEqual(classify("see https://dev.notion.so/chat?t=abc for context"), .ignore)
		XCTAssertEqual(classify(""), .ignore)
	}
}

final class ClipboardGuardTests: XCTestCase {
	let chatOnly = "https://dev.notion.so/chat?t=abc"
	let chatWithPage = "https://dev.notion.so/chat?t=abc&p=bbbb1111bbbb1111bbbb1111bbbb0001"
	let start = Date(timeIntervalSince1970: 1_000)

	func testFirstCopyOfChatLinkIsCleared() {
		var guardian = ClipboardGuard()
		XCTAssertEqual(guardian.handle(chatOnly, at: start), .clear)
	}

	func testFirstCopyOfChatLinkWithPageIsReplaced() {
		var guardian = ClipboardGuard()
		XCTAssertEqual(
			guardian.handle(chatWithPage, at: start),
			.replace("https://dev.notion.so/p/bbbb1111bbbb1111bbbb1111bbbb0001")
		)
	}

	func testSecondCopyInsideWindowIsKept() {
		var guardian = ClipboardGuard(allowWindow: 10)
		_ = guardian.handle(chatOnly, at: start)
		XCTAssertEqual(guardian.handle(chatOnly, at: start + 9), .allowOverride)
	}

	func testSecondCopyAfterWindowIsStopped() {
		var guardian = ClipboardGuard(allowWindow: 10)
		_ = guardian.handle(chatOnly, at: start)
		XCTAssertEqual(guardian.handle(chatOnly, at: start + 11), .clear)
	}

	func testOverrideIsOneShot() {
		var guardian = ClipboardGuard(allowWindow: 10)
		_ = guardian.handle(chatOnly, at: start)
		_ = guardian.handle(chatOnly, at: start + 1)
		XCTAssertEqual(guardian.handle(chatOnly, at: start + 2), .clear)
	}

	func testDifferentChatLinkDoesNotGetOverride() {
		var guardian = ClipboardGuard(allowWindow: 10)
		_ = guardian.handle(chatOnly, at: start)
		XCTAssertEqual(guardian.handle(chatWithPage, at: start + 1), .replace("https://dev.notion.so/p/bbbb1111bbbb1111bbbb1111bbbb0001"))
	}

	func testOrdinaryTextIsLeftAlone() {
		var guardian = ClipboardGuard()
		XCTAssertEqual(guardian.handle("hello", at: start), .leave)
	}
}
