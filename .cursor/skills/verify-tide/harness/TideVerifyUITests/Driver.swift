import XCTest

final class Driver: XCTestCase {
    func testDrive() throws {
        continueAfterFailure = false
        executionTimeAllowance = 180

        let environment = ProcessInfo.processInfo.environment
        guard let scriptPath = environment["TIDE_VERIFY_SCRIPT"], !scriptPath.isEmpty else {
            XCTFail("TIDE_VERIFY_SCRIPT must point at a command file")
            return
        }
        guard let logPath = environment["TIDE_VERIFY_LOG"], !logPath.isEmpty else {
            XCTFail("TIDE_VERIFY_LOG must point at a transcript file")
            return
        }

        let script = try String(contentsOfFile: scriptPath, encoding: .utf8)
        var transcript = ""
        func record(_ line: String) {
            transcript += line + "\n"
            try? transcript.write(toFile: logPath, atomically: true, encoding: .utf8)
            print(line)
        }

        let app = XCUIApplication(bundleIdentifier: "ru.pukhanov.Tide")
        app.activate()

        for rawLine in script.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            let tokens = tokenize(line)
            guard let command = tokens.first else { continue }
            let args = Array(tokens.dropFirst())
            record("RUN \(line)")

            switch command {
            case "wait-id":
                let element = identified(app, try require(args, 0, command))
                let timeout = timeoutValue(args, index: 1)
                XCTAssertTrue(element.waitForExistence(timeout: timeout), "missing id \(args[0])")
                record("OK wait-id \(args[0])")
            case "wait-label":
                let element = labeled(app, try require(args, 0, command))
                let timeout = timeoutValue(args, index: 1)
                XCTAssertTrue(element.waitForExistence(timeout: timeout), "missing label \(args[0])")
                record("OK wait-label \(args[0])")
            case "missing-id":
                let element = identified(app, try require(args, 0, command))
                let timeout = timeoutValue(args, index: 1, fallback: 5)
                XCTAssertTrue(element.waitForNonExistence(timeout: timeout), "id still present \(args[0])")
                record("OK missing-id \(args[0])")
            case "tap-id":
                let element = identified(app, try require(args, 0, command))
                XCTAssertTrue(element.waitForExistence(timeout: 10), "missing id \(args[0])")
                element.tap()
                record("OK tap-id \(args[0])")
            case "tap-label":
                let element = labeled(app, try require(args, 0, command))
                XCTAssertTrue(element.waitForExistence(timeout: 10), "missing label \(args[0])")
                element.tap()
                record("OK tap-label \(args[0])")
            case "type-id":
                let identifier = try require(args, 0, command)
                let text = try require(args, 1, command)
                let element = identified(app, identifier)
                XCTAssertTrue(element.waitForExistence(timeout: 10), "missing id \(identifier)")
                element.tap()
                element.typeText(text)
                record("OK type-id \(identifier)")
            case "exists-id":
                let identifier = try require(args, 0, command)
                XCTAssertTrue(identified(app, identifier).exists, "missing id \(identifier)")
                record("OK exists-id \(identifier)")
            case "selected-id":
                let identifier = try require(args, 0, command)
                let element = identified(app, identifier)
                XCTAssertTrue(element.waitForExistence(timeout: 10), "missing id \(identifier)")
                XCTAssertTrue(element.isSelected, "id not selected \(identifier)")
                record("OK selected-id \(identifier)")
            case "enabled-id":
                let identifier = try require(args, 0, command)
                let element = identified(app, identifier)
                XCTAssertTrue(element.waitForExistence(timeout: 10), "missing id \(identifier)")
                XCTAssertTrue(element.isEnabled, "id disabled \(identifier)")
                record("OK enabled-id \(identifier)")
            case "disabled-id":
                let identifier = try require(args, 0, command)
                let element = identified(app, identifier)
                XCTAssertTrue(element.waitForExistence(timeout: 10), "missing id \(identifier)")
                XCTAssertFalse(element.isEnabled, "id enabled \(identifier)")
                record("OK disabled-id \(identifier)")
            case "snapshot":
                let path = try require(args, 0, command)
                try app.debugDescription.write(toFile: path, atomically: true, encoding: .utf8)
                record("OK snapshot \(path)")
            case "screenshot":
                let path = try require(args, 0, command)
                let data = XCUIScreen.main.screenshot().pngRepresentation
                try data.write(to: URL(fileURLWithPath: path), options: .atomic)
                record("OK screenshot \(path)")
            case "swipe-up":
                app.swipeUp()
                record("OK swipe-up")
            case "swipe-down":
                app.swipeDown()
                record("OK swipe-down")
            default:
                XCTFail("unknown command \(command)")
            }
        }

        record("DONE")
    }

    private func identified(_ app: XCUIApplication, _ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    private func labeled(_ app: XCUIApplication, _ label: String) -> XCUIElement {
        let buttons = app.buttons[label]
        if buttons.exists { return buttons }
        let matches = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label))
        return matches.firstMatch
    }

    private func require(_ args: [String], _ index: Int, _ command: String) throws -> String {
        guard args.indices.contains(index) else {
            XCTFail("\(command) is missing argument \(index + 1)")
            throw DriverError.missingArgument
        }
        return args[index]
    }

    private func timeoutValue(_ args: [String], index: Int, fallback: TimeInterval = 10) -> TimeInterval {
        guard args.indices.contains(index), let value = TimeInterval(args[index]) else { return fallback }
        return value
    }

    private func tokenize(_ line: String) -> [String] {
        var tokens: [String] = []
        var current = ""
        var quoted = false
        for character in line {
            if character == "\"" {
                quoted.toggle()
                continue
            }
            if character.isWhitespace && !quoted {
                if !current.isEmpty {
                    tokens.append(current)
                    current = ""
                }
                continue
            }
            current.append(character)
        }
        if !current.isEmpty { tokens.append(current) }
        return tokens
    }
}

private enum DriverError: Error {
    case missingArgument
}
