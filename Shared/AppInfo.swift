import Foundation

enum AppInfo {
    /// The copyright notice, from the app's Info.plist (set once for every app
    /// by the project-level INFOPLIST_KEY_NSHumanReadableCopyright build setting).
    static var copyright: String {
        Bundle.main.object(forInfoDictionaryKey: "NSHumanReadableCopyright") as? String
            ?? "Copyright © 2026 Texas Theatre Technologies. All rights reserved."
    }
}
