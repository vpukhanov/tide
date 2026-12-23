import XCTest

final class CaptureDriver: XCTestCase {
    func testDrive() throws {
        continueAfterFailure = false
        executionTimeAllowance = 600

        let environment = ProcessInfo.processInfo.environment
        guard let scriptPath = environment["TIDE_CAPTURE_SCRIPT"], !scriptPath.isEmpty else {
            XCTFail("TIDE_CAPTURE_SCRIPT must point at a command file")
            return
        }
        guard let handshake = environment["TIDE_CAPTURE_HANDSHAKE"], !handshake.isEmpty else {
            XCTFail("TIDE_CAPTURE_HANDSHAKE must point at a directory")
            return
        }

        let script = try String(contentsOfFile: scriptPath, encoding: .utf8)
        let app = XCUIApplication(bundleIdentifier: "ru.pukhanov.Tide")
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

        for rawLine in script.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            let tokens = tokenize(line)
            guard let command = tokens.first else { continue }
            let args = Array(tokens.dropFirst())

            switch command {
            case "activate":
                app.activate()
            case "wait-id":
                let element = identified(app, try require(args, 0, command))
                XCTAssertTrue(element.waitForExistence(timeout: timeoutValue(args, index: 1)), "missing id \(args[0])")
            case "wait-label":
                let element = labeled(app, try require(args, 0, command))
                XCTAssertTrue(element.waitForExistence(timeout: timeoutValue(args, index: 1)), "missing label \(args[0])")
            case "tap-id":
                let element = identified(app, try require(args, 0, command))
                XCTAssertTrue(element.waitForExistence(timeout: 10), "missing id \(args[0])")
                element.tap()
            case "tap-label":
                let element = firstExistingLabel(app, args)
                XCTAssertTrue(element.waitForExistence(timeout: 10), "missing labels \(args)")
                element.tap()
            case "swipe-up":
                app.swipeUp()
            case "swipe-up-until-id":
                let identifier = try require(args, 0, command)
                var attempts = 0
                while !onScreen(identified(app, identifier)) && attempts < 8 {
                    app.swipeUp()
                    attempts += 1
                }
                XCTAssertTrue(onScreen(identified(app, identifier)), "id \(identifier) is not on screen")
            case "hinge-open":
                let hinge = try XCTUnwrap(XCUIDevice.shared.hinge)
                hinge.angle = .pi
                sleep(2)
            case "hinge-close":
                if let hinge = XCUIDevice.shared.hinge {
                    hinge.angle = 0
                    sleep(2)
                }
            case "home":
                XCUIDevice.shared.press(.home)
                sleep(1)
            case "widget-preview":
                try openWidgetPreview(springboard)
            case "capture":
                let name = try require(args, 0, command)
                let ready = URL(fileURLWithPath: handshake).appendingPathComponent("\(name).ready")
                let done = URL(fileURLWithPath: handshake).appendingPathComponent("\(name).done")
                try Data("ready".utf8).write(to: ready)
                let deadline = Date().addingTimeInterval(60)
                while !FileManager.default.fileExists(atPath: done.path) {
                    if Date() > deadline {
                        XCTFail("host did not finish capture \(name)")
                        return
                    }
                    Thread.sleep(forTimeInterval: 0.2)
                }
            default:
                XCTFail("unknown command \(command)")
            }
        }
    }

    private func openWidgetPreview(_ springboard: XCUIApplication) throws {
        XCUIDevice.shared.press(.home)
        sleep(1)
        tapIfPresent(springboard, labels: ["Done", "Готово"])
        tapIfPresent(springboard, labels: ["Close", "Закрыть"])
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)).press(forDuration: 1.2)
        sleep(1)
        try tapFirst(springboard, labels: ["Edit", "Изменить"])
        sleep(1)
        try tapFirst(springboard, labels: ["Add Widget", "Добавить виджет"])
        sleep(1)
        let search = springboard.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 8), "widget search missing")
        search.tap()
        search.typeText("Tide")
        sleep(1)
        let tide = springboard.cells["Tide"]
        XCTAssertTrue(tide.waitForExistence(timeout: 8), "Tide widget cell missing")
        tide.tap()
        sleep(2)
        XCTAssertTrue(widgetPreviewIsReady(springboard), "widget preview missing")
        dismissKeyboardIfPresent(springboard)
    }

    private func widgetPreviewIsReady(_ springboard: XCUIApplication) -> Bool {
        let titles = ["Tide Check-In", "Чек-ин в Tide"]
        for title in titles where springboard.staticTexts[title].waitForExistence(timeout: 4) {
            return addWidgetPreviewButton(springboard).waitForExistence(timeout: 4)
        }
        return addWidgetPreviewButton(springboard).waitForExistence(timeout: 4)
    }

    private func addWidgetPreviewButton(_ springboard: XCUIApplication) -> XCUIElement {
        springboard.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] %@ OR label CONTAINS[c] %@", "Add Widget", "Добавить виджет")
        ).firstMatch
    }

    private func dismissKeyboardIfPresent(_ springboard: XCUIApplication) {
        let keyboard = springboard.keyboards.firstMatch
        guard keyboard.exists else { return }
        keyboard.swipeDown()
        sleep(1)
    }

    private func tapIfPresent(_ app: XCUIApplication, labels: [String]) {
        for label in labels where app.buttons[label].exists {
            app.buttons[label].tap()
            sleep(1)
            return
        }
    }

    private func tapFirst(_ app: XCUIApplication, labels: [String]) throws {
        for label in labels {
            let button = app.buttons[label]
            if button.waitForExistence(timeout: 2) {
                button.tap()
                return
            }
        }
        XCTFail("missing buttons \(labels)")
        throw DriverError.missingArgument
    }

    private func identified(_ app: XCUIApplication, _ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    private func onScreen(_ element: XCUIElement) -> Bool {
        element.exists && element.isHittable
    }

    private func labeled(_ app: XCUIApplication, _ label: String) -> XCUIElement {
        let buttons = app.buttons[label]
        if buttons.exists { return buttons }
        return app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    private func firstExistingLabel(_ app: XCUIApplication, _ labels: [String]) -> XCUIElement {
        for label in labels {
            let element = labeled(app, label)
            if element.exists { return element }
        }
        return labeled(app, labels.first ?? "")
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
