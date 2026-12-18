import AppKit

@MainActor final class Dummy: BridgeTarget {
    var rectangles: (window: CGRect, content: CGRect) {
        (CGRect(x: 120, y: 90, width: 800, height: 478), CGRect(x: 0, y: 28, width: 800, height: 450))
    }
    let frame: Frame
    init() throws {
        let context = CGContext(
            data: nil, width: 1600, height: 956, bitsPerComponent: 8, bytesPerRow: 6400,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.setFillColor(red: 0, green: 1, blue: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 900, width: 1600, height: 56))
        context.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 450, width: 1600, height: 450))
        context.setFillColor(red: 0, green: 0, blue: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 1600, height: 450))
        let capture = CGRect(x: 0, y: 0, width: 800, height: 478)
        let viewport = try Viewport(capture: capture, crop: Crop.suggested(for: capture.size))
        precondition(viewport.point(horizontal: 640, vertical: 360) == (400, 253))
        precondition(viewport.point(horizontal: 1279, vertical: 719) == (799, 477))
        frame = try viewport.frame(from: context.makeImage()!)
        let bytes = try frame.bgr()
        precondition(Array(bytes.prefix(3)) == [0, 0, 255] && Array(bytes.suffix(3)) == [255, 0, 0])
        precondition(frame.preview != nil)
    }
    func screenshot() async throws -> Frame { frame }
    func press(horizontal: Int, vertical: Int) throws { print("down", horizontal, vertical) }
    func move(horizontal: Int, vertical: Int) throws { print("move", horizontal, vertical) }
    func release() throws { print("up") }
}

@main struct Probe {
    @MainActor static func main() async throws {
        setbuf(stdout, nil)
        print("Controller", String(cString: controllerVersion()))
        let env = ProcessInfo.processInfo.environment
        if let app = env["BRIDGE_MAA_APP"] {
            let url = URL(fileURLWithPath: app, isDirectory: true)
            guard let client = MAAClient(at: url) else { fatalError("Failed to recognize selected MAA") }
            precondition(MAAClient(at: client.url) == client)
            if env["BRIDGE_EXPECT_OFFICIAL"] == "1" {
                precondition(MAAClient(at: url, automatic: true) == client)
                precondition(MAAClient.discover() == client)
                print("PASS  automatic signed MAA detection")
            } else {
                print("PASS  manual MAA selection")
            }
        }
        precondition(MAAClient(at: URL(fileURLWithPath: "/System/Applications/Calculator.app")) == nil)
        let selected = CommandLine.arguments.dropFirst().first.map { argument -> MAAClient in
            let url = URL(fileURLWithPath: argument, isDirectory: true)
            precondition(MAAClient(at: url, automatic: true) == nil)
            return MAAClient(at: url)!
        }
        let pid = getppid()
        let server = BridgeServer(target: try Dummy(), port: 0) { clientPort, serverPort in
            if let selected { return selected.allows(port: clientPort, serverPort: serverPort) }
            return ownsConnection(pid, clientPort, serverPort)
        }
        server.ready = { print("READY", $0) }
        server.status = { print($0) }
        server.failed = { print("STOP", $0) }
        try server.start()
        try await Task.sleep(for: .seconds(60))
        server.stop()
    }
}
