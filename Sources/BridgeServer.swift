import AppKit
import Network

private enum WireError: Error { case disconnected, invalidRequest }

extension Data {
    fileprivate init<Integer: FixedWidthInteger>(network value: Integer) {
        self = Swift.withUnsafeBytes(of: value.bigEndian) { Data($0) }
    }

    fileprivate func word(at offset: Int) -> Int {
        (Int(self[startIndex + offset]) << 8) | Int(self[startIndex + offset + 1])
    }
}

extension NWConnection {
    fileprivate func readExactly(_ size: Int) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            receive(minimumIncompleteLength: size, maximumLength: size) { data, _, _, error in
                if let data, data.count == size {
                    continuation.resume(returning: data)
                } else if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(throwing: WireError.disconnected)
                }
            }
        }
    }

    fileprivate func write(_ data: Data) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            send(
                content: data,
                completion: .contentProcessed { error in
                    if let error { continuation.resume(throwing: error) } else { continuation.resume() }
                })
        }
    }
}

@MainActor final class BridgeServer {
    static let port: UInt16 = 17179
    static let address = "127.0.0.1:\(port)"
    private let requestedPort: UInt16
    var boundPort: UInt16? { listener?.port?.rawValue }
    var ready: (UInt16) -> Void = { _ in }
    private let target: BridgeTarget
    private let authorize: @MainActor (UInt16, UInt16) -> Bool
    private var listener: NWListener?
    private var client: NWConnection?
    private var session: Task<Void, Never>?
    private var pressed = false
    private var receivedFrame = false
    private var frameCount = 0
    var status: (String) -> Void = { _ in }
    var failed: (String) -> Void = { _ in }
    var updatePreview: (CGImage?, Int) -> Void = { _, _ in }

    init(target: BridgeTarget, port: UInt16, authorize: @escaping @MainActor (UInt16, UInt16) -> Bool) {
        self.target = target
        self.requestedPort = port
        self.authorize = authorize
    }

    func start() throws {
        let tcp = NWProtocolTCP.Options()
        tcp.noDelay = true
        let parameters = NWParameters(tls: nil, tcp: tcp)
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: requestedPort)!)
        parameters.allowLocalEndpointReuse = true
        let service = try NWListener(using: parameters)
        listener = service
        service.stateUpdateHandler = { [weak self, weak service] state in
            Task { @MainActor in
                guard let self, let service, self.listener === service else { return }
                switch state {
                case .ready:
                    guard let port = self.boundPort else {
                        self.failed("无法获取监听端口。")
                        return
                    }
                    self.status("等待 MAA 连接")
                    self.ready(port)
                case .failed(let error), .waiting(let error):
                    self.stop()
                    self.failed("无法监听 \(Self.address)。\(error.localizedDescription)")
                default: break
                }
            }
        }
        service.newConnectionHandler = { [weak self, weak service] peer in
            Task { @MainActor in
                guard let self, let service, self.listener === service else {
                    peer.cancel()
                    return
                }
                self.accept(peer)
            }
        }
        service.start(queue: .main)
    }

    func stop() {
        listener?.cancel()
        listener = nil
        session?.cancel()
        closeClient()
    }

    private func closeClient() {
        if pressed { try? target.release() }
        pressed = false
        receivedFrame = false
        client?.cancel()
        client = nil
        session = nil
    }

    private func accept(_ peer: NWConnection) {
        guard client == nil, case .hostPort(_, let port) = peer.endpoint else {
            peer.cancel()
            return
        }
        guard let boundPort, authorize(port.rawValue, boundPort) else {
            peer.cancel()
            status("连接来源验证失败。请停止连接，确认所选 MAA 与正在运行的版本一致。")
            return
        }
        client = peer
        peer.start(queue: .main)
        session = Task { [weak self] in
            guard let self, self.client === peer else { return }
            do {
                try await self.serve(peer)
            } catch {
                guard self.client === peer else { return }
                self.closeClient()
                if error is NWError || error is WireError {
                    self.status("连接已断开，等待 MAA 重新连接")
                } else {
                    self.stop()
                    self.failed(error.localizedDescription)
                }
            }
        }
    }

    private func serve(_ peer: NWConnection) async throws {
        guard try await peer.readExactly(4) == Data("MAA\0".utf8) else { throw WireError.invalidRequest }
        try Task.checkCancellation()
        try await peer.write(Data("OKAY".utf8))
        try Task.checkCancellation()
        status("MAA 已连接")
        while !Task.isCancelled {
            let length = try await peer.readExactly(2).word(at: 0)
            guard length == 4 || length == 9 else { throw WireError.invalidRequest }
            let request = try await peer.readExactly(length)
            try Task.checkCancellation()
            let command = String(decoding: request.prefix(4), as: UTF8.self)
            switch (command, length) {
            case ("VERN", 4): try await peer.write(Data(network: UInt32(3)))
            case ("SIZE", 4):
                try await peer.write(Data(network: UInt16(Frame.width)) + Data(network: UInt16(Frame.height)))
            case ("BGR\u{1}", 4), ("SCRN", 4):
                let frame = try await target.screenshot()
                try Task.checkCancellation()
                let bgr = command != "SCRN"
                let bytes = bgr ? try frame.bgr() : frame.rgba
                var header = Data()
                if bgr {
                    header.append(Data(network: UInt32(Frame.width)))
                    header.append(Data(network: UInt32(Frame.height)))
                }
                header.append(Data(network: UInt32(bytes.count)))
                try await peer.write(header)
                try await peer.write(bytes)
                try Task.checkCancellation()
                receivedFrame = true
                frameCount += 1
                updatePreview(frame.preview, frameCount)
            case ("TUCH", 9):
                guard receivedFrame else { throw BridgeError("请先用优化加速模式获取游戏画面，再开始操作。") }
                try touch(request)
            case ("RECT", 4):
                let bounds = target.rectangles
                var response = Data()
                for rectangle in [bounds.window, bounds.content] {
                    for field in [rectangle.minX, rectangle.minY, rectangle.width, rectangle.height] {
                        response.append(Data(network: Int16(clamping: Int(field.rounded()))))
                    }
                }
                try await peer.write(response)
            case ("BNDL", 4):
                throw BridgeError("请在 MAA 的连接设置中将截图模式改为 ｢优化加速模式｣，再启动连接。")
            case ("TERM", 4): throw BridgeError("MAA 请求结束游戏，直连已停止。请手动退出游戏。")
            default: throw WireError.invalidRequest
            }
        }
    }

    private func touch(_ request: Data) throws {
        let horizontal = Int(Int16(bitPattern: UInt16(request.word(at: 5))))
        let vertical = Int(Int16(bitPattern: UInt16(request.word(at: 7))))
        switch request[request.startIndex + 4] {
        case 0 where !pressed:
            guard (0..<Frame.width).contains(horizontal), (0..<Frame.height).contains(vertical) else {
                throw BridgeError("MAA 的按下坐标超出画面范围，已停止连接。")
            }
            try target.press(horizontal: horizontal, vertical: vertical)
            pressed = true
        case 1 where pressed:
            try target.move(
                horizontal: min(max(0, horizontal), Frame.width - 1),
                vertical: min(max(0, vertical), Frame.height - 1))
        case 3 where pressed:
            try target.release()
            pressed = false
        default: throw WireError.invalidRequest
        }
    }
}
