import AppKit
import Security

/// Only one explicitly selected application may use a session.
struct MAAClient: Equatable {
    static let officialID = "com.hguandl.MeoAsstMac"
    let url: URL
    let identifier: String
    let executable: URL
    let digest: Data

    var name: String { url.deletingPathExtension().lastPathComponent }

    init?(at candidate: URL, automatic: Bool = false) {
        let path = candidate.standardizedFileURL.resolvingSymlinksInPath()
        guard path.pathExtension == "app", let bundle = Bundle(url: path),
            let identifier = bundle.bundleIdentifier, !identifier.isEmpty,
            let executable = bundle.executableURL?.resolvingSymlinksInPath(),
            executable.path == path.appendingPathComponent("Contents/MacOS/MAA").path,
            FileManager.default.isExecutableFile(atPath: executable.path),
            FileManager.default.fileExists(
                atPath: path.appendingPathComponent("Contents/Frameworks/libMaaCore.dylib").path)
        else { return nil }

        var diskCode: SecStaticCode?
        guard SecStaticCodeCreateWithPath(path as CFURL, [], &diskCode) == errSecSuccess, let diskCode,
            let digest = Self.codeDigest(diskCode)
        else { return nil }
        if automatic {
            // Only auto-select the signed distributor observed on MAA v6.23.4.
            var requirement: SecRequirement?
            let rule =
                "anchor apple generic and identifier \"\(Self.officialID)\" and certificate leaf[subject.OU] = \"29V29Y67P2\""
            guard identifier == Self.officialID,
                SecRequirementCreateWithString(rule as CFString, [], &requirement) == errSecSuccess, let requirement,
                SecStaticCodeCheckValidity(diskCode, SecCSFlags(rawValue: kSecCSBasicValidateOnly), requirement)
                    == errSecSuccess
            else { return nil }
        }
        self.url = path
        self.identifier = identifier
        self.executable = executable
        self.digest = digest
    }

    private static func codeDigest(_ code: SecStaticCode) -> Data? {
        var info: CFDictionary?
        guard SecCodeCopySigningInformation(code, [], &info) == errSecSuccess else { return nil }
        return (info as? [String: Any])?[kSecCodeInfoUnique as String] as? Data
    }

    @MainActor static func discover() -> Self? {
        let standard = URL(fileURLWithPath: "/Applications/MAA.app", isDirectory: true)
        let installed = NSWorkspace.shared.urlsForApplications(withBundleIdentifier: officialID)
        return ([standard] + installed).lazy.compactMap { Self(at: $0, automatic: true) }.first
    }

    @MainActor func allows(port: UInt16, serverPort: UInt16) -> Bool {
        NSRunningApplication.runningApplications(withBundleIdentifier: identifier).contains { app in
            guard app.bundleURL?.resolvingSymlinksInPath().path == url.path,
                app.executableURL?.resolvingSymlinksInPath().path == executable.path,
                ownsConnection(app.processIdentifier, port, serverPort)
            else { return false }
            var guest: SecCode?
            let attributes = [kSecGuestAttributePid as String: app.processIdentifier] as CFDictionary
            guard SecCodeCopyGuestWithAttributes(nil, attributes, [], &guest) == errSecSuccess, let guest,
                SecCodeCheckValidity(guest, [], nil) == errSecSuccess
            else { return false }
            var installed: SecStaticCode?
            guard SecCodeCopyStaticCode(guest, [], &installed) == errSecSuccess, let installed else { return false }
            return Self.codeDigest(installed) == digest
        }
    }
}
