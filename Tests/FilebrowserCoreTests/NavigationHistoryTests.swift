import Foundation
import Testing
@testable import FilebrowserCore

@Suite struct NavigationHistoryTests {
    let a = URL(filePath: "/a/"), b = URL(filePath: "/b/"), c = URL(filePath: "/c/"), d = URL(filePath: "/d/")

    @Test func emptyHistoryHasNowhereToGo() {
        var history = NavigationHistory()
        #expect(history.back.isEmpty && history.forward.isEmpty)
        #expect(history.goBack(from: a) == nil)
        #expect(history.goForward(from: a) == nil)
        #expect(history == NavigationHistory())
    }

    @Test func backBackForwardLandsOnMiddle() {
        var history = NavigationHistory()
        history.visit(from: a)
        history.visit(from: b)
        #expect(history.goBack(from: c) == b)
        #expect(history.goBack(from: b) == a)
        #expect(history.goBack(from: a) == nil)
        #expect(history.goForward(from: a) == b)
        #expect(history.back == [a] && history.forward == [c])
    }

    @Test func visitAfterBackDropsForward() {
        var history = NavigationHistory()
        history.visit(from: a)
        history.visit(from: b)
        _ = history.goBack(from: c)
        history.visit(from: b)
        #expect(history.forward.isEmpty)
        #expect(history.back == [a, b])
        #expect(history.goForward(from: d) == nil)
    }
}
