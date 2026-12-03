import SwiftUI
import UniformTypeIdentifiers

struct LaunchdJobCreationView: View {
    private struct DailyTimeRow: Identifiable {
        let id = UUID()
        var date: Date
    }

    let onCreate: (LaunchdJobDraft) async throws -> Void
    private let original: LaunchdJobDraft?

    @Environment(\.dismiss) private var dismiss
    @State private var label = ""
    @State private var executable = ""
    @State private var arguments = ""
    @State private var additionalPath = ""
    @State private var usesInterval = false
    @State private var dailyTimes = [DailyTimeRow(date: Self.pickerDate(hour: 9, minute: 0))]
    @State private var intervalMinutes = "60"
    @State private var isChoosingFile = false
    @State private var isCreating = false
    @State private var errorMessage: String?

    init(draft: LaunchdJobDraft? = nil, onCreate: @escaping (LaunchdJobDraft) async throws -> Void) {
        original = draft
        self.onCreate = onCreate
        guard let draft else { return }
        _label = State(initialValue: draft.label)
        _executable = State(initialValue: draft.executable)
        _arguments = State(initialValue: draft.arguments.joined(separator: "\n"))
        _additionalPath = State(initialValue: draft.additionalPath)
        switch draft.schedule {
        case let .daily(times):
            _dailyTimes = State(initialValue: times.map { DailyTimeRow(date: Self.pickerDate(hour: $0.hour, minute: $0.minute)) })
        case let .interval(minutes):
            _usesInterval = State(initialValue: true)
            _intervalMinutes = State(initialValue: String(minutes))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(original == nil ? "新增定时任务" : "编辑定时任务")
                .font(.title2.bold())

            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 12) {
                GridRow {
                    Text("任务标识")
                    TextField("例如 local.bing-search", text: $label)
                        .accessibilityLabel("任务标识")
                        .disabled(original != nil)
                }
                GridRow {
                    Text("程序")
                    HStack {
                        TextField("程序名或路径，例如 bing-search", text: $executable)
                            .accessibilityLabel("程序名或路径")
                        Button("选择文件…") { isChoosingFile = true }
                    }
                }
                GridRow(alignment: .top) {
                    Text("参数")
                    VStack(alignment: .leading, spacing: 4) {
                        TextEditor(text: $arguments)
                            .font(.system(.body, design: .monospaced))
                            .autocorrectionDisabled()
                            .frame(height: 60)
                            .border(.quaternary)
                            .accessibilityLabel("程序参数，每行一个")
                        Text("每行一个参数，空格会保留。例如将 -n 和 3 分两行填写。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                GridRow {
                    Text("重复方式")
                    Picker("重复方式", selection: $usesInterval) {
                        Text("每天").tag(false)
                        Text("固定间隔").tag(true)
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                }
                GridRow(alignment: .top) {
                    if usesInterval {
                        Text("间隔")
                        HStack {
                            TextField("60", text: $intervalMinutes)
                                .frame(width: 72)
                                .accessibilityLabel("间隔分钟数")
                            Text("分钟")
                        }
                    } else {
                        Text("执行时间")
                        dailyTimePicker
                    }
                }
            }
            DisclosureGroup("运行环境") {
                VStack(alignment: .leading, spacing: 4) {
                    LabeledContent("附加 PATH") {
                        TextField("~/.local/bin:/opt/homebrew/bin", text: $additionalPath)
                            .accessibilityLabel("附加 PATH")
                    }
                    Text("选填。若程序依赖其他命令，可填写这些命令所在的目录，多个目录用英文冒号分隔。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 6)
            }

            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            HStack {
                Spacer()
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(isCreating ? "正在保存…" : (original == nil ? "创建并启用" : "保存修改"), action: save)
                    .keyboardShortcut(.defaultAction)
                    .disabled(label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                              || executable.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(24)
        .frame(width: 490)
        .disabled(isCreating)
        .interactiveDismissDisabled(isCreating)
        .fileImporter(isPresented: $isChoosingFile, allowedContentTypes: [.item]) { result in
            switch result {
            case .success(let url):
                executable = url.path
            case .failure(let error):
                if (error as? CocoaError)?.code != .userCancelled {
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    private var dailyTimePicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach($dailyTimes) { $row in
                            HStack {
                                DatePicker("执行时间", selection: $row.date, displayedComponents: .hourAndMinute)
                                    .labelsHidden()
                                Button {
                                    let id = row.id
                                    dailyTimes.removeAll { $0.id == id }
                                } label: {
                                    Label("移除此时间", systemImage: "minus.circle").labelStyle(.iconOnly)
                                }
                                .buttonStyle(.borderless)
                                .disabled(dailyTimes.count == 1)
                            }
                            .id(row.id)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .onChange(of: dailyTimes.count) { oldCount, newCount in
                    if newCount > oldCount, let id = dailyTimes.last?.id {
                        proxy.scrollTo(id, anchor: .bottom)
                    }
                }
            }
            .frame(height: CGFloat(min(dailyTimes.count, 4) * 30 - 4))
            Button {
                let last = dailyTimes.last?.date ?? Self.pickerDate(hour: 8, minute: 0)
                let next = Self.pickerCalendar.date(byAdding: .hour, value: 1, to: last) ?? last
                dailyTimes.append(DailyTimeRow(date: next))
            } label: {
                Label("添加时间", systemImage: "plus")
            }
        }
        .environment(\.calendar, Self.pickerCalendar)
        .environment(\.timeZone, Self.pickerCalendar.timeZone)
    }

    // The pickers store wall-clock hours and minutes, independent of DST on today's date.
    private static let pickerCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    private static func pickerDate(hour: Int, minute: Int) -> Date {
        Date(timeIntervalSince1970: TimeInterval(hour * 3600 + minute * 60))
    }

    private func save() {
        guard !isCreating else { return }
        let draftSchedule: LaunchdJobDraft.Schedule
        if usesInterval {
            guard let minutes = Int(intervalMinutes), minutes > 0 else {
                errorMessage = "请输入大于 0 的整数分钟数。"
                return
            }
            draftSchedule = .interval(minutes: minutes)
        } else {
            draftSchedule = .daily(dailyTimes.map {
                let calendar = Self.pickerCalendar
                return .init(hour: calendar.component(.hour, from: $0.date),
                             minute: calendar.component(.minute, from: $0.date))
            })
        }

        let programArguments: [String]
        if let original, arguments == original.arguments.joined(separator: "\n") {
            programArguments = original.arguments
        } else {
            programArguments = arguments.split(whereSeparator: \.isNewline).map(String.init)
        }
        let draft = LaunchdJobDraft(
            label: label.trimmingCharacters(in: .whitespacesAndNewlines),
            executable: executable.trimmingCharacters(in: .whitespacesAndNewlines),
            arguments: programArguments,
            schedule: draftSchedule,
            additionalPath: additionalPath
        )
        isCreating = true
        errorMessage = nil
        Task {
            defer { isCreating = false }
            do {
                try await onCreate(draft)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
