"""Drive the mock bridge with loopback sockets, optionally also with an installed MaaCore."""

import ctypes as ct
import os
from pathlib import Path
import socket
import struct
import subprocess
import sys
import tempfile
import time


def receive(sock, length):
    data = bytearray()
    while len(data) < length:
        chunk = sock.recv(length - len(data))
        assert chunk, "unexpected EOF"
        data.extend(chunk)
    return data


def expect_close(sock):
    try:
        assert sock.recv(1) == b""
    except ConnectionResetError:
        pass


def test_wire(address):
    # The fixture authorizes only its parent. An unrelated process must not receive an OKAY.
    other = """import socket,sys
s = socket.create_connection(('127.0.0.1', int(sys.argv[1])), timeout=4)
try:
    s.sendall(b'MAA\\0')
    assert s.recv(1) == b''
except (ConnectionResetError, BrokenPipeError):
    pass
"""
    subprocess.run([sys.executable, "-c", other, str(address[1])], check=True, timeout=8)
    print("PASS  unrelated process rejected")
    with socket.create_connection(address, timeout=4) as sock:
        sock.sendall(b"MA")
        time.sleep(0.01)
        sock.sendall(b"A\0\0\4VERN\0\4SIZE\0\4SCRN")
        assert receive(sock, 16) == b"OKAY" + struct.pack("!IHHI", 3, 1280, 720, 1280 * 720 * 4)
        pixels = receive(sock, 1280 * 720 * 4)
        assert pixels[:4] == b"\xff\0\0\xff" and pixels[-4:] == b"\0\0\xff\xff"
        sock.sendall(b"\0\4BGR\1")
        assert struct.unpack("!III", receive(sock, 12)) == (1280, 720, 1280 * 720 * 3)
        pixels = receive(sock, 1280 * 720 * 3)
        assert pixels[:3] == b"\0\0\xff" and pixels[-3:] == b"\xff\0\0"
        print("PASS  split handshake, protocol v3, 1280 × 720 RGBA / BGR, pixel order")
        with socket.create_connection(address, timeout=4) as second:
            expect_close(second)
        for phase, x, y in [(0, 960, 320), (1, 420, 115), (1, -1, 920), (3, 420, 115), (0, 640, 200)]:
            sock.sendall(struct.pack("!H4sBhh", 9, b"TUCH", phase, x, y))
        sock.sendall(b"\0\4RECT")
        assert struct.unpack("!8h", receive(sock, 16)) == (120, 90, 800, 478, 0, 28, 800, 450)
    time.sleep(0.2)
    with socket.create_connection(address, timeout=4) as sock:
        sock.sendall(b"MAA\0\0\4SIZE")
        assert receive(sock, 8) == b"OKAY" + struct.pack("!HH", 1280, 720)
        sock.sendall(b"\0\x7f")
        expect_close(sock)
    print("PASS  single-client enforcement, window geometry, reconnect, invalid length rejected")
    time.sleep(0.15)


def test_core(address, app, userdir):
    contents = app / "Contents"
    lib = ct.CDLL(str(contents / "Frameworks/libMaaCore.dylib"))
    text, ptr, byte, num, large = ct.c_char_p, ct.c_void_p, ct.c_uint8, ct.c_int32, ct.c_uint64

    def method(name, result, *args):
        fn = getattr(lib, "Asst" + name)
        fn.argtypes = args
        fn.restype = result
        return fn

    version = method("GetVersion", text)().decode()
    assert method("SetUserDir", byte, text)(bytes(userdir))
    for path in [contents / "Resources", contents / "Resources/resource/platform_diff/iOS"]:
        assert method("LoadResource", byte, text)(bytes(path))
    for config in [b"MacBGR", b"CompatMac"]:
        handle = method("Create", ptr)()
        assert handle
        try:
            assert method("SetInstanceOption", byte, ptr, num, text)(handle, 2, b"MacPlayTools")
            endpoint = ("%s:%s" % address).encode()
            assert method("Connect", byte, ptr, text, text, text)(handle, b"", endpoint, config)
            assert method("AsyncScreencap", num, ptr, byte)(handle, 1) > 0
            data = ct.create_string_buffer(1280 * 720 * 3)
            size = method("GetImageBgr", large, ptr, ptr, large)(handle, data, len(data))
            assert size == len(data) and data[:3] == b"\0\0\xff" and data[-3:] == b"\xff\0\0"
            assert method("AsyncClick", num, ptr, num, num, byte)(handle, 640, 360, 1) > 0
            time.sleep(0.15)
            print(f"PASS  MaaCore {version} {config.decode()} on synthetic target, {size} bytes")
        finally:
            method("Destroy", None, ptr)(handle)
            time.sleep(0.2)


def main():
    if not __debug__:
        raise RuntimeError("Run without python -O to enable assertions.")
    app = os.environ.get("BRIDGE_MAA_APP")
    with tempfile.TemporaryDirectory() as temp:
        server = subprocess.Popen([sys.argv[1]], stdout=subprocess.PIPE, text=True, cwd=temp)
        try:
            while True:
                line = server.stdout.readline().strip()
                assert line, "fixture exited before reporting its port"
                if line.startswith("READY "):
                    address = ("127.0.0.1", int(line.split()[1]))
                    break
                print(line)
            test_wire(address)
            if app:
                test_core(address, Path(app).resolve(), Path(temp))
            with socket.create_connection(address, timeout=4) as sock:
                sock.sendall(b"MAA\0\0\4BNDL")
                assert receive(sock, 4) == b"OKAY"
                expect_close(sock)
            time.sleep(0.15)
        finally:
            server.terminate()
            result = server.communicate(timeout=4)[0]
        assert "down 960 320\nmove 420 115\nmove 0 719\nup\ndown 640 200\nup" in result, result
        if app:
            assert result.count("down 640 360\nup") == 2, result
        assert "优化加速模式" in result, result
        print("PASS  mock drag, bounds clamp, touch release on disconnect, unsupported mode stopped")


if __name__ == "__main__":
    main()
