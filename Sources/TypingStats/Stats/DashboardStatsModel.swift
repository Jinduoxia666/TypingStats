import Combine

struct DashboardStatsSnapshot: Equatable {
    let todayKeystrokes: Int
    let otherDevicesTodayKeystrokes: Int
    let keystrokesPerCharacter: Double
    let devices: [SyncedDeviceInfo]
    var deviceCount: Int { max(devices.count, 1) }

    var todayKeystrokesMerged: Int {
        todayKeystrokes + otherDevicesTodayKeystrokes
    }
}

@MainActor
final class DashboardStatsModel: ObservableObject {
    @Published private(set) var snapshot = DashboardStatsSnapshot(
        todayKeystrokes: 0,
        otherDevicesTodayKeystrokes: 0,
        keystrokesPerCharacter: CharEstimate.defaultFactor,
        devices: []
    )

    func update(
        todayKeystrokes: Int,
        otherDevicesTodayKeystrokes: Int,
        keystrokesPerCharacter: Double,
        devices: [SyncedDeviceInfo]
    ) {
        let next = DashboardStatsSnapshot(
            todayKeystrokes: todayKeystrokes,
            otherDevicesTodayKeystrokes: otherDevicesTodayKeystrokes,
            keystrokesPerCharacter: keystrokesPerCharacter,
            devices: devices
        )
        if snapshot != next {
            snapshot = next
        }
    }
}
