import ServiceManagement

/// Start at Login, through `SMAppService.mainApp`. Nothing is cached: System Settings can change
/// it behind Cran's back, so every read asks macOS again.
enum LoginItem {
    enum State {
        case on
        case off
        /// Registered and waiting on the person, which is also how a switch turned off in System
        /// Settings looks.
        case awaitingApproval
        /// macOS cannot find the bundle the registration names.
        case lost

        var isOn: Bool { self == .on }

        var note: String? {
            switch self {
            case .on, .off: nil
            case .awaitingApproval: "waiting on approval in System Settings"
            case .lost: "macOS cannot find the bundle"
            }
        }

        var menuTitle: String {
            note.map { "Start at Login (\($0))" } ?? "Start at Login"
        }
    }

    static var state: State {
        switch SMAppService.mainApp.status {
        case .enabled: .on
        case .notRegistered: .off
        case .requiresApproval: .awaitingApproval
        case .notFound: .lost
        @unknown default: .lost
        }
    }

    static func set(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            report(
                "Start at Login could not be turned \(enabled ? "on" : "off"): "
                    + error.localizedDescription)
        }
    }

    static func flip() {
        let state = state
        if state == .awaitingApproval {
            SMAppService.openSystemSettingsLoginItems()
        } else {
            set(!state.isOn)
        }
    }
}
