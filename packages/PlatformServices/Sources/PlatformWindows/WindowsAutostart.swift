#if os(Windows)
import Foundation
import WinSDK

public struct WindowsAutostart {
    public static let name = "org.telegram.Autostart"

    private let command: String
    var folder = #"Software\Microsoft\Windows\CurrentVersion"#

    public static var isPossible: Bool {
        var length: UINT32 = 0
        return GetCurrentPackageFullName(&length, nil) == APPMODEL_ERROR_NO_PACKAGE
    }

    public init?(executable: String) {
        command = "\"\(executable.replacingOccurrences(of: "/", with: "\\"))\""
        guard command.utf16.count <= WindowsShellLink.pathLimit else { return nil }
    }

    private var run: String { folder + #"\Run"# }
    private var approval: String { folder + #"\Explorer\StartupApproved\Run"# }

    private func value(at key: String) -> ArraySlice<UInt8>? {
        WindowsRegistryReader(root: HKEY_CURRENT_USER, access: REGSAM(KEY_QUERY_VALUE)).value(Self.name, at: key)?.1
    }

    public var isOn: Bool {
        guard let entry = value(at: run), (value(at: approval)?.first ?? 0) & 1 == 0 else { return false }
        return String(data: Data(entry), encoding: .utf16LittleEndian)?.caseInsensitiveCompare(command + "\0") == .orderedSame
    }

    public func set(_ on: Bool) {
        let name = Array(Self.name.utf16) + [0], entry = Array(command.utf16) + [0]
        for key in [run, approval] { RegDeleteKeyValueW(HKEY_CURRENT_USER, Array(key.utf16) + [0], name) }
        if on { RegSetKeyValueW(HKEY_CURRENT_USER, Array(run.utf16) + [0], name, DWORD(REG_SZ), entry, DWORD(entry.count * 2)) }
    }
}
#endif
