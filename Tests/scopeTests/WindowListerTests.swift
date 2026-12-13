// Joining the window server's list with what each app says about its windows.

import ApplicationServices
import CoreGraphics
import Testing
@testable import scope

private let slow: pid_t = 10, quick: pid_t = 20

private func onScreen(_ id: CGWindowID, pid: pid_t, z: Int) -> WindowLister.OnScreen {
    .init(id: id, pid: pid, frame: CGRect(x: 0, y: 0, width: 800, height: 600), z: z)
}

private func described(_ title: String, pid: pid_t, listed: Bool = true) -> WindowLister.Known {
    .init(element: AXUIElementCreateApplication(pid), title: title, listed: listed)
}

@Suite("Window list")
struct WindowListerTests {
    @Test("an app that does not answer in time keeps its rows, titled as it last described them: a busy app costs fresh titles, not the switcher")
    func slowAppKeepsRows() {
        let screen = [onScreen(1, pid: slow, z: 0), onScreen(2, pid: quick, z: 1)]
        var known: [CGWindowID: WindowLister.Known] = [:]
        _ = WindowLister.merge(screen, answers: [slow: [1: described("old", pid: slow)],
                                                 quick: [2: described("b", pid: quick)]], known: &known)

        let windows = WindowLister.merge(screen, answers: [quick: [2: described("b2", pid: quick)]], known: &known)
        #expect(windows.map(\.id) == [1, 2])
        #expect(windows.map(\.title) == ["old", "b2"])
    }

    @Test("a window an app answered without is forgotten, not brought back from an older answer when the app is next slow")
    func forgetsUndescribed() {
        let screen = [onScreen(1, pid: slow, z: 0)]
        var known: [CGWindowID: WindowLister.Known] = [:]
        _ = WindowLister.merge(screen, answers: [slow: [1: described("a", pid: slow)]], known: &known)
        _ = WindowLister.merge(screen, answers: [slow: [:]], known: &known)

        #expect(WindowLister.merge(screen, answers: [:], known: &known).isEmpty)
    }
}
