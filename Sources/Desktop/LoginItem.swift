import AppKit
import ServiceManagement

/// Monterey manages the main application in Users & Groups. Only show an
/// on/off switch when the system can report and change its actual state.
struct LoginItem {
    let state: (() -> NSControl.StateValue)?
    let change: () throws -> Void

    static var current: LoginItem {
        guard #available(macOS 13.0, *) else { return .monterey }
        return LoginItem(
            state: {
                switch SMAppService.mainApp.status {
                case .enabled: return .on
                case .requiresApproval: return .mixed
                default: return .off
                }
            },
            change: {
                let item = SMAppService.mainApp
                if item.status == .enabled {
                    try item.unregister()
                } else if item.status != .requiresApproval {
                    try item.register()
                }
                if item.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            })
    }

    static let monterey = LoginItem(state: nil) {
        let alert = NSAlert()
        alert.messageText = "在 macOS 12 上设置登录时启动"
        alert.informativeText = """
            先把 YarnCat 拖进“应用程序”。在“系统偏好设置”中打开“用户与群组”，选择当前账户，再点“登录项”。

            点“＋”添加 YarnCat。若要关闭，选中 YarnCat 后点“－”。
            """
        alert.addButton(withTitle: "打开用户与群组")
        alert.addButton(withTitle: "取消")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let workspace = NSWorkspace.shared
        let pane = URL(fileURLWithPath: "/System/Library/PreferencePanes/Accounts.prefPane")
        if !workspace.open(pane),
            let preferences = workspace.urlForApplication(withBundleIdentifier: "com.apple.systempreferences")
        {
            workspace.open(preferences)
        }
    }
}
