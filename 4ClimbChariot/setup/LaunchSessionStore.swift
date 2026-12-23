//
//  LaunchSessionStore.swift
//

import Foundation

/// Launch-flow persistence: saved document URL and the native-only flag live in UserDefaults.
final class LaunchSessionStore {
    static let shared = LaunchSessionStore()

    private static let installMarkerKey = "launch_flow_install_marker"
    private static let lastURLKey = "sessionAnchorURL"
    private static let nativeShellKey = "launch_flow_remote_blocked"

    private init() {}

    /// Clears saved launch-flow state the first time this install runs.
    func resetIfFreshInstall() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: Self.installMarkerKey) else { return }

        clearAll()
        defaults.set(true, forKey: Self.installMarkerKey)
    }

    func clearAll() {
        savedLastURL = nil
        hasShownNativeShell = false
    }

    /// URL left in the web view after the redirect chain finishes.
    var savedLastURL: URL? {
        get {
            guard let raw = UserDefaults.standard.string(forKey: Self.lastURLKey),
                  let url = URL(string: raw) else {
                return nil
            }
            return url
        }
        set {
            if let newValue {
                UserDefaults.standard.set(newValue.absoluteString, forKey: Self.lastURLKey)
            } else {
                UserDefaults.standard.removeObject(forKey: Self.lastURLKey)
            }
        }
    }

    /// Set when the probe received an HTTP status other than 200. Later launches stay native.
    var hasShownNativeShell: Bool {
        get { UserDefaults.standard.bool(forKey: Self.nativeShellKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.nativeShellKey) }
    }
}
