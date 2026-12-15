import Foundation
import XCTest
@testable import TypingStats

final class LaunchdJobCreationTests: XCTestCase {
    private let library = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    private let draft = LaunchdJobDraft(
        label: "com.example.bing-search", executable: "/usr/bin/true",
        arguments: ["two words", "$HOME", "", "中文"], schedule: .daily([.init(hour: 9, minute: 15)])
    )

    override func setUpWithError() throws {
        try FileManager.default.createDirectory(at: library, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: library)
    }

    func testDailyAgentIsPublishedBeforeLoadingAndPreservesArguments() throws {
        var registered: URL?
        try LaunchdService.createJob(draft, libraryDirectory: library, labelInUse: { _ in false }) { file in
            registered = file
            let data = try Data(contentsOf: file)
            let plist = try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
            XCTAssertEqual(plist["Label"] as? String, self.draft.label)
            XCTAssertEqual(plist["ProgramArguments"] as? [String], [self.draft.executable] + self.draft.arguments)
            XCTAssertEqual(LaunchdSchedule(plist: plist).calendarIntervals, [.init(minute: 15, hour: 9)])
            XCTAssertNil(plist["RunAtLoad"])
            let log = try XCTUnwrap(plist["StandardOutPath"] as? String)
            XCTAssertEqual(plist["StandardErrorPath"] as? String, log)
            XCTAssertTrue(FileManager.default.fileExists(atPath: (log as NSString).deletingLastPathComponent))
        }
        XCTAssertEqual(registered?.path, library.appendingPathComponent("LaunchAgents/\(draft.label).plist").path)
        let directory = library.appendingPathComponent("LaunchAgents")
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: directory.path), ["\(draft.label).plist"])
    }

    func testResolvesCLIFromAdditionalPathAndMakesItAvailableToChildProcesses() throws {
        let bin = library.appendingPathComponent("CLI binaries")
        let executable = bin.appendingPathComponent("bing-search")
        try FileManager.default.createDirectory(at: bin, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(atPath: executable.path, withDestinationPath: "/usr/bin/true")
        var job = draft
        job.executable = "bing-search"
        job.additionalPath = bin.path
        job.schedule = .interval(minutes: 30)
        try LaunchdService.createJob(job, libraryDirectory: library, labelInUse: { _ in false }) { file in
            let data = try Data(contentsOf: file)
            let plist = try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
            XCTAssertEqual((plist["ProgramArguments"] as? [String])?.first, executable.path)
            XCTAssertEqual((plist["EnvironmentVariables"] as? [String: String])?["PATH"]?.components(separatedBy: ":").first, bin.path)
            XCTAssertEqual(LaunchdSchedule(plist: plist).startInterval, 1_800)
            XCTAssertNil(plist["StartCalendarInterval"])
        }
    }

    func testFailedRegistrationRollsBackAndAllowsRetry() throws {
        let file = library.appendingPathComponent("LaunchAgents/\(draft.label).plist")
        XCTAssertThrowsError(try LaunchdService.createJob(draft, libraryDirectory: library, labelInUse: { _ in false }) { _ in
            throw CocoaError(.fileReadNoPermission)
        })
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        try LaunchdService.createJob(draft, libraryDirectory: library, labelInUse: { _ in false }) { _ in }
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
    }

    func testExistingLabelOrFileIsNeverReplaced() throws {
        let directory = library.appendingPathComponent("LaunchAgents")
        let file = directory.appendingPathComponent("\(draft.label).plist")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        XCTAssertThrowsError(try LaunchdService.createJob(draft, libraryDirectory: library, labelInUse: { _ in true }) { _ in XCTFail() })
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        let original = Data("existing job".utf8)
        try original.write(to: file)
        XCTAssertThrowsError(try LaunchdService.createJob(draft, libraryDirectory: library, labelInUse: { _ in false }) { _ in XCTFail() })
        XCTAssertEqual(try Data(contentsOf: file), original)
    }

    func testInvalidInputNeverWritesAnAgent() throws {
        func reject(_ change: (inout LaunchdJobDraft) -> Void) {
            var invalid = draft
            change(&invalid)
            XCTAssertThrowsError(try LaunchdService.createJob(invalid, libraryDirectory: library, labelInUse: { _ in false }) { _ in XCTFail() })
        }
        reject { $0.label = "../other" }
        reject { $0.executable = library.path }
        reject { $0.executable = "./relative-tool" }
        reject { $0.schedule = .daily([.init(hour: 24, minute: 0)]) }
        reject { $0.schedule = .daily([]) }
        reject { $0.schedule = .daily([.init(hour: 9, minute: 0), .init(hour: 9, minute: 0)]) }
        reject { $0.schedule = .interval(minutes: 0) }
        reject { $0.schedule = .interval(minutes: .max) }
        reject { $0.additionalPath = "relative/path" }
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: library.path), [])
    }

    func testEditingDisabledAgentChangesScheduleWithoutLoadingIt() throws {
        let file = try createAgentForEditing()
        var edited = draft
        edited.schedule = .interval(minutes: 45)
        edited.arguments = ["-n", "3"]
        try LaunchdService.updateJob(edited, file: file, logs: logs, isLoaded: false, isDisabled: true) {
            XCTFail("Should not unload a disabled agent")
        } bootstrap: { _ in
            XCTFail("Should not enable a disabled agent")
        }
        let data = try Data(contentsOf: file)
        let plist = try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        XCTAssertEqual(plist["StartInterval"] as? Int, 2700)
        XCTAssertNil(plist["StartCalendarInterval"])
        XCTAssertEqual(plist["ProgramArguments"] as? [String], [draft.executable, "-n", "3"])
        XCTAssertEqual(plist["StandardOutPath"] as? String, logs.appendingPathComponent("\(draft.label).log").path)
    }

    func testEditingLoadedAgentRestoresOriginalIfReloadFails() throws {
        let file = try createAgentForEditing()
        let original = try Data(contentsOf: file)
        var edited = draft
        edited.schedule = .interval(minutes: 45)
        var steps = [String]()
        XCTAssertThrowsError(try LaunchdService.updateJob(
            edited, file: file, logs: logs, isLoaded: true, isDisabled: false
        ) {
            steps.append("unload")
        } bootstrap: { file in
            if try Data(contentsOf: file) != original {
                steps.append("load edited")
                throw CocoaError(.fileReadNoPermission)
            }
            steps.append("restore")
        })
        XCTAssertEqual(steps, ["unload", "load edited", "restore"])
        XCTAssertEqual(try Data(contentsOf: file), original)
    }

    private var logs: URL { library.appendingPathComponent("Logs/TypingStats") }

    func testEditsDailyScheduleBetweenSingleTimeAndMultipleTimes() throws {
        let file = try createAgentForEditing()
        var edited = draft
        edited.schedule = .daily([.init(hour: 18, minute: 30), .init(hour: 9, minute: 15)])
        try LaunchdService.updateJob(edited, file: file, logs: logs, isLoaded: false, isDisabled: false,
                                    bootout: {}, bootstrap: { _ in })
        let data = try Data(contentsOf: file)
        let plist = try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        XCTAssertEqual(LaunchdSchedule(plist: plist).descriptions, ["每天 09:15", "每天 18:30"])
        try LaunchdService.updateJob(draft, file: file, logs: logs, isLoaded: false, isDisabled: false,
                                    bootout: {}, bootstrap: { _ in })
        let restoredData = try Data(contentsOf: file)
        let restored = try XCTUnwrap(PropertyListSerialization.propertyList(from: restoredData, format: nil) as? [String: Any])
        XCTAssertEqual(restored["StartCalendarInterval"] as? [String: Int], ["Hour": 9, "Minute": 15])
    }

    private func createAgentForEditing() throws -> URL {
        try LaunchdService.createJob(draft, libraryDirectory: library, labelInUse: { _ in false }) { _ in }
        return library.appendingPathComponent("LaunchAgents/\(draft.label).plist")
    }
}
