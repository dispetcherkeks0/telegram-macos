#if os(Windows)
import Foundation
@testable import PlatformWindows
import WinSDK
import XCTest

final class WindowsAutostartTests: XCTestCase {
    private let folder = #"Software\TelegramAutostartTests-"# + UUID().uuidString

    override func tearDown() { RegDeleteTreeW(HKEY_CURRENT_USER, Array(folder.utf16) + [0]) }

    private func make(_ program: String = "C:/Program Files/Telegram/Telegram.exe") -> WindowsAutostart {
        var made = WindowsAutostart(executable: program)!
        made.folder = folder
        return made
    }

    private func write(_ value: [UInt8], _ type: DWORD, at key: String, name: String = WindowsAutostart.name) {
        XCTAssertEqual(RegSetKeyValueW(HKEY_CURRENT_USER, Array((folder + key).utf16) + [0], Array(name.utf16) + [0], type, value, DWORD(value.count)), ERROR_SUCCESS)
    }

    private func command(_ name: String = WindowsAutostart.name) -> String? {
        var text = [UInt16](repeating: 0, count: 512), size = DWORD(1024)
        let status = RegGetValueW(HKEY_CURRENT_USER, Array((folder + #"\Run"#).utf16) + [0], Array(name.utf16) + [0], DWORD(RRF_RT_REG_SZ), nil, &text, &size)
        return status == ERROR_SUCCESS ? String(decoding: text.prefix { $0 != 0 }, as: UTF16.self) : nil
    }

    func testTheEntryFollowsTheSwitchAndTheSwitchFollowsTheEntry() {
        XCTAssertFalse(make().isOn)
        make().set(true)
        XCTAssertEqual(command(), #""C:\Program Files\Telegram\Telegram.exe""#)
        XCTAssertTrue(make(#"c:\program files\Telegram\telegram.exe"#).isOn)
        XCTAssertFalse(make(#"C:\New\Telegram.exe"#).isOn, "the program was moved")
        XCTAssertNil(WindowsAutostart(executable: #"C:\"# + String(repeating: "a", count: 260)), "Windows starts no longer command")
        for (first, on) in [(UInt8(2), true), (3, false), (6, true), (7, false)] {
            write([first] + Array(repeating: 0, count: 11), DWORD(REG_BINARY), at: #"\Explorer\StartupApproved\Run"#)
            XCTAssertEqual(make().isOn, on, "the Task Manager wrote \(first)")
        }
        make().set(true)
        XCTAssertTrue(make().isOn)
        write([0x41, 0, 0, 0], DWORD(REG_SZ), at: #"\Run"#, name: "Telegram Desktop")
        make().set(false)
        XCTAssertFalse(make().isOn)
        XCTAssertNil(command())
        XCTAssertEqual(command("Telegram Desktop"), "A", "an entry of another program stays")
    }
}
#endif
