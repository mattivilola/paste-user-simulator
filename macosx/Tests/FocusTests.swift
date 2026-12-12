import ApplicationServices

@main
struct FocusTests {
    typealias Mode = TypingSession.Mode
    typealias Failure = TypingSession.StartFailure

    @MainActor static func main() throws {
        func check(_ role: String, _ expected: Result<Mode, Failure>,
                   subrole: String? = nil, app: String? = nil, compatibility: Bool = false,
                   secure: Bool = false, window: Bool = true, focusedWindow: Bool = false) {
            do {
                let mode = try Mode.resolve(role: role, subrole: subrole, bundleID: app, hasWindow: window,
                                            isFocusedWindow: focusedWindow, allowCompatibility: compatibility,
                                            secureInput: secure)
                precondition(expected == .success(mode), "Unexpected typing mode for \(role)")
            } catch let error as Failure {
                precondition(expected == .failure(error), "Unexpected rejection for \(role): \(error)")
            } catch { fatalError("Unexpected error: \(error)") }
        }

        let sublime = "com.sublimetext.4"
        for enabled in [false, true] {
            check(kAXTextAreaRole, .success(.field), app: "com.brave.Browser", compatibility: enabled)
            check(kAXTextFieldRole, .success(.field), compatibility: enabled)
            check(kAXTextFieldRole, .failure(.secure), subrole: kAXSecureTextFieldSubrole, compatibility: enabled)
            check(kAXButtonRole, .failure(.noField), compatibility: enabled)
            check(kAXWindowRole, .failure(.noField), subrole: kAXStandardWindowSubrole,
                  compatibility: enabled, focusedWindow: true)
            check(kAXWindowRole, enabled ? .success(.compatibility) : .failure(.needsCompatibility),
                  subrole: kAXStandardWindowSubrole, app: sublime, compatibility: enabled, focusedWindow: true)
        }
        check(kAXWindowRole, .failure(.noField), subrole: kAXDialogSubrole, app: sublime,
              compatibility: true, focusedWindow: true)
        check(kAXWindowRole, .failure(.noField), subrole: kAXStandardWindowSubrole, app: sublime,
              compatibility: true, focusedWindow: false)
        check(kAXWindowRole, .failure(.secure), subrole: kAXStandardWindowSubrole, app: sublime,
              compatibility: true, secure: true, focusedWindow: true)
        for role in ["AXWebArea", kAXGroupRole] {
            check(role, .failure(.needsCompatibility))
            check(role, .success(.compatibility), compatibility: true)
            check(role, .failure(.unavailable), compatibility: true, window: false)
            check(role, .failure(.secure), compatibility: true, secure: true)
        }
        let terminal = "com.mattivilola.leanterm"
        check(kAXWindowRole, .success(.compatibility), subrole: kAXStandardWindowSubrole,
              app: terminal, compatibility: true, focusedWindow: true)
        try TypingSession.validateInput("test ä🙂", bundleID: terminal)
        for control in ["\r", "\n", "\r\n", "\t", "\u{1B}", "\u{2028}"] {
            try TypingSession.validateInput("test" + control, bundleID: sublime)
            do {
                try TypingSession.validateInput("test" + control, bundleID: terminal)
                fatalError("Terminal would receive a control character")
            } catch Failure.terminalControl {}
        }
        print("PASS focus detection and compatibility safeguards")
    }
}
