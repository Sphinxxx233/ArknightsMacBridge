// Compile this fixture together with an unmodified checkout of MaaMacGui's client files.
import AppKit

@main struct GuideClient {
    @MainActor static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        Task { @MainActor in
            do {
                try await Task.sleep(for: .milliseconds(450))
                guard var client = MaaToolsClient(to: CommandLine.arguments[1]) else {
                    throw MaaToolsError.handshakeFailed
                }
                let version = try await client.version()
                let size = try await client.resolution()
                let rect = try await client.bounds()
                let (resolution, data) = try await client.bgrScreenshot()
                precondition(version == 3 && size == (1280, 720) && resolution == (1280, 720))
                precondition(rect.window.size == (800, 478) && rect.content.size == (800, 450))
                precondition(data.count == 1280 * 720 * 3)
                print("PASS  MaaMacGui resolution guide, v3, 1280 × 720, \(data.count) bytes")
                exit(0)
            } catch {
                print("Client failed", error)
                exit(1)
            }
        }
        app.run()
    }
}
