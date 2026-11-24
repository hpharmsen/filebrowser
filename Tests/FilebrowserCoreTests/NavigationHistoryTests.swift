import Foundation
import Testing
@testable import FilebrowserCore

@Suite struct NavigationHistoryTests {
    let a = URL(filePath: "/a/"), b = URL(filePath: "/b/"), c = URL(filePath: "/c/"), d = URL(filePath: "/d/")

    @Test func emptyHistoryHasNowhereToGo() {
        var history = NavigationHistory()
        #expect(history.back.isEmpty && history.forward.isEmpty)
        history.goBack(from: a)
        history.goForward(from: a)
        #expect(history == NavigationHistory())
    }

    @Test func backBackForwardLandsOnMiddle() {
        var history = NavigationHistory()
        history.visit(from: a)
        history.visit(from: b)
        history.goBack(from: c)
        history.goBack(from: b)
        history.goBack(from: a)
        #expect(history.back.isEmpty && history.forward == [c, b])
        history.goForward(from: a)
        #expect(history.back == [a] && history.forward == [c])
    }

    @Test func visitAfterBackDropsForward() {
        var history = NavigationHistory()
        history.visit(from: a)
        history.visit(from: b)
        history.goBack(from: c)
        history.visit(from: b)
        #expect(history.forward.isEmpty)
        history.goForward(from: d)
        #expect(history.back == [a, b])
    }
}
