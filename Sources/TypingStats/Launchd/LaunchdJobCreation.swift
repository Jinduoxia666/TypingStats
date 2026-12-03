import Foundation

struct LaunchdJobDraft: Identifiable {
    struct DailyTime: Hashable {
        let hour: Int
        let minute: Int

        var isValid: Bool { (0...23).contains(hour) && (0...59).contains(minute) }

        init(hour: Int, minute: Int) {
            self.hour = hour
            self.minute = minute
        }

        init?(calendarEntry: [String: Int]) {
            guard calendarEntry.count == 2,
                  let hour = calendarEntry["Hour"], let minute = calendarEntry["Minute"] else { return nil }
            self.init(hour: hour, minute: minute)
            guard isValid else { return nil }
        }
    }

    enum Schedule {
        case daily([DailyTime])
        case interval(minutes: Int)
    }

    var label: String
    var executable: String
    var arguments: [String]
    var schedule: Schedule
    var additionalPath: String = ""
    var id: String { label }

    fileprivate func propertyList(logFile: URL) throws -> [String: Any] {
        guard label.range(of: #"\A[A-Za-z0-9][A-Za-z0-9._-]*\z"#, options: .regularExpression) != nil,
              !label.hasPrefix("com.apple.") else {
            throw CreationError("请使用以字母或数字开头的任务标识，可包含点、短横线和下划线，避开 com.apple. 前缀。")
        }
        guard !arguments.contains(where: { $0.utf8.contains(0) }) else {
            throw CreationError("参数包含无效的空字符。")
        }

        let localBin = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".local/bin").path
        let extra = additionalPath.split(separator: ":").map { (String($0) as NSString).expandingTildeInPath }
        guard extra.allSatisfy({ $0.hasPrefix("/") && !$0.utf8.contains(0) }) else {
            throw CreationError("附加 PATH 请使用绝对路径或以 ~/ 开头的路径，多个目录用冒号分隔。")
        }
        let defaults = [localBin, "/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin"]
        var paths = extra + defaults.filter { !extra.contains($0) }
        let entry = (executable as NSString).expandingTildeInPath
        let candidates = entry.contains("/") ? [entry] : paths.map { ($0 as NSString).appendingPathComponent(entry) }
        guard !entry.isEmpty, !entry.utf8.contains(0),
              let program = candidates.first(where: { path in
                  guard path.hasPrefix("/"), FileManager.default.isExecutableFile(atPath: path) else { return false }
                  let target = URL(fileURLWithPath: path).resolvingSymlinksInPath()
                  return (try? target.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true
              }) else {
            throw CreationError("找不到可执行程序，请检查程序路径、执行权限或附加 PATH。")
        }
        let programDirectory = (program as NSString).deletingLastPathComponent
        if !paths.contains(programDirectory) { paths.insert(programDirectory, at: extra.count) }
        var plist: [String: Any] = [
            "Label": label,
            "ProgramArguments": [program] + arguments,
            "EnvironmentVariables": ["PATH": paths.joined(separator: ":")],
            "StandardOutPath": logFile.path,
            "StandardErrorPath": logFile.path,
        ]
        switch schedule {
        case let .daily(times):
            guard !times.isEmpty, times.allSatisfy(\.isValid) else {
                throw CreationError("请至少填写一个有效的每日执行时间。")
            }
            guard Set(times).count == times.count else {
                throw CreationError("每日执行时间有重复，请调整后再保存。")
            }
            let entries = times.sorted { ($0.hour, $0.minute) < ($1.hour, $1.minute) }
                .map { ["Hour": $0.hour, "Minute": $0.minute] }
            plist["StartCalendarInterval"] = entries.count == 1 ? entries[0] as Any : entries
        case let .interval(minutes):
            guard (1...Int(Int32.max) / 60).contains(minutes) else { throw CreationError("执行间隔超出范围，请输入有效的分钟数。") }
            plist["StartInterval"] = minutes * 60
        }
        return plist
    }
}

private struct CreationError: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

extension LaunchdService {
    static func editableDraft(for job: LaunchdJob) -> LaunchdJobDraft? {
        guard job.source == .user, let path = job.plistPath,
              let logs = LaunchdJobSource.user.directoryURL?.deletingLastPathComponent()
                  .appendingPathComponent("Logs/TypingStats", isDirectory: true),
              let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else { return nil }
        return try? editableDraft(label: job.label, data: data, logs: logs)
    }

    private static func editableDraft(label: String, data: Data, logs: URL) throws -> LaunchdJobDraft {
        let log = logs.appendingPathComponent("\(label).log").path
        guard let plist = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              plist["Label"] as? String == label,
              plist["StandardOutPath"] as? String == log,
              plist["StandardErrorPath"] as? String == log,
              let args = plist["ProgramArguments"] as? [String], let executable = args.first else {
            throw CreationError("此任务不能通过此表单编辑。")
        }
        let schedule: LaunchdJobDraft.Schedule
        switch (plist["StartCalendarInterval"], plist["StartInterval"]) {
        case (let calendar?, nil):
            let entries = (calendar as? [[String: Int]]) ?? (calendar as? [String: Int]).map { [$0] } ?? []
            let times = entries.compactMap(LaunchdJobDraft.DailyTime.init(calendarEntry:))
            guard !times.isEmpty, times.count == entries.count else {
                throw CreationError("此任务使用了表单不支持的调度规则。")
            }
            schedule = .daily(times)
        case (nil, let seconds as Int) where seconds > 0 && seconds % 60 == 0:
            schedule = .interval(minutes: seconds / 60)
        default:
            throw CreationError("此任务使用了表单不支持的调度规则。")
        }
        let path = (plist["EnvironmentVariables"] as? [String: String])?["PATH"] ?? ""
        return LaunchdJobDraft(label: label, executable: executable, arguments: Array(args.dropFirst()),
                               schedule: schedule, additionalPath: path)
    }

    static func updateJob(_ draft: LaunchdJobDraft) throws {
        guard let job = loadJobs().first(where: { $0.label == draft.label }),
              job.source == .user, let path = job.plistPath,
              let logs = LaunchdJobSource.user.directoryURL?.deletingLastPathComponent()
                  .appendingPathComponent("Logs/TypingStats", isDirectory: true) else {
            throw CreationError("找不到可编辑的用户任务。")
        }
        guard job.pid == nil else { throw CreationError("任务正在运行，请等本次执行结束后再保存。") }
        try updateJob(draft, file: URL(fileURLWithPath: path), logs: logs, isLoaded: job.isLoaded,
                      isDisabled: job.isDisabled) {
            try require(launchctl(["bootout", "\(userDomain)/\(draft.label)"]), command: "bootout")
        } bootstrap: { file in
            try require(launchctl(["bootstrap", userDomain, file.path]), command: "bootstrap")
        }
    }

    static func updateJob(
        _ draft: LaunchdJobDraft, file: URL, logs: URL, isLoaded: Bool, isDisabled: Bool,
        bootout: () throws -> Void, bootstrap: (URL) throws -> Void
    ) throws {
        let original = try Data(contentsOf: file)
        let previous = try editableDraft(label: draft.label, data: original, logs: logs)
        guard var plist = try PropertyListSerialization.propertyList(from: original, format: nil) as? [String: Any] else {
            throw CreationError("无法读取任务配置。")
        }
        let updated = try draft.propertyList(logFile: logs.appendingPathComponent("\(draft.label).log"))
        plist["ProgramArguments"] = updated["ProgramArguments"]
        plist["StartCalendarInterval"] = updated["StartCalendarInterval"]
        plist["StartInterval"] = updated["StartInterval"]
        if draft.additionalPath != previous.additionalPath || draft.executable != previous.executable {
            var environment = plist["EnvironmentVariables"] as? [String: Any] ?? [:]
            environment["PATH"] = (updated["EnvironmentVariables"] as? [String: String])?["PATH"]
            plist["EnvironmentVariables"] = environment
        }
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        if data == original { return }
        let shouldReload = isLoaded && !isDisabled
        if shouldReload { try bootout() }
        var didWrite = false
        do {
            try data.write(to: file, options: .atomic)
            didWrite = true
            if shouldReload { try bootstrap(file) }
        } catch let updateError {
            do {
                if didWrite { try original.write(to: file, options: .atomic) }
                if shouldReload { try bootstrap(file) }
            } catch {
                throw CreationError("\(updateError.localizedDescription)\n恢复原任务失败：\(error.localizedDescription)")
            }
            throw updateError
        }
    }

    static func createJob(
        _ draft: LaunchdJobDraft,
        libraryDirectory: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library"),
        labelInUse: (String) -> Bool = LaunchdService.labelInUse,
        bootstrap: (URL) throws -> Void = { file in
            try require(launchctl(["bootstrap", userDomain, file.path]), command: "bootstrap")
        }
    ) throws {
        let agents = libraryDirectory.appendingPathComponent("LaunchAgents", isDirectory: true)
        let logs = libraryDirectory.appendingPathComponent("Logs/TypingStats", isDirectory: true)
        let file = agents.appendingPathComponent("\(draft.label).plist")
        let plist = try draft.propertyList(logFile: logs.appendingPathComponent("\(draft.label).log"))
        let conflict = CreationError("任务标识 \(draft.label) 已被使用，请更换标识。")
        guard !labelInUse(draft.label) else { throw conflict }
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)

        let manager = FileManager.default
        try manager.createDirectory(at: logs, withIntermediateDirectories: true)
        try manager.createDirectory(at: agents, withIntermediateDirectories: true)
        // Publish the complete plist in one step. A hard link fails if another
        // writer has already claimed the filename, including a dangling symlink.
        let temporary = agents.appendingPathComponent(".\(UUID().uuidString).tmp")
        try data.write(to: temporary, options: .atomic)
        defer { try? manager.removeItem(at: temporary) }
        do {
            try manager.linkItem(at: temporary, to: file)
        } catch CocoaError.fileWriteFileExists {
            throw conflict
        }
        do {
            try bootstrap(file)
        } catch let registrationError {
            do {
                try manager.removeItem(at: file)
            } catch {
                throw CreationError("\(registrationError.localizedDescription)\n清理 \(file.path) 失败：\(error.localizedDescription)")
            }
            throw registrationError
        }
    }
}
