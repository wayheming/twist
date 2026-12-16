import Testing
@testable import TwistCore

/// Реальні notify з капсули Triki 212044103 (~/triki-probe/probe.py).
private let capture: [[UInt8]] = [
    hex("21 00 00 00 00"),
    hex("22 00 c3 ff ef ff 0e 00 f4 ff 04 00 35 07 22 00 e2 ff 97 ff"),
    hex("53 00 f3 ff 0b 00 2a 08 22 00 e8 ff 70 00 55 00 f3 ff 0c 00"),
    hex("29 08"),
]

private func hex(_ s: String) -> [UInt8] { s.split(separator: " ").map { UInt8($0, radix: 16)! } }

@Test func decodesRealCapture() {
    var parser = FrameParser()
    let frames = capture.flatMap { parser.feed($0) }
    #expect(frames.count == 3)
    let f = frames[0]
    #expect(abs(f.gyro.x - (-61 / TrikiProtocol.gyroLSB)) < 1e-9)
    #expect(abs(f.accel.z - 1845 / 2048) < 1e-9)
    #expect(f.button == false)
    #expect(abs(frames[1].accelMagnitude - 1.0) < 0.05)  // спокій ≈ 1 g
}

@Test func reassemblesFrameSplitAtAnyByte() {
    let bytes = capture.joined().map { $0 }
    for cut in 1..<bytes.count {
        var parser = FrameParser()
        let n = parser.feed(bytes[..<cut]).count + parser.feed(bytes[cut...]).count
        #expect(n == 3, "розріз на \(cut)")
    }
}

@Test func skipsUnknownMessagesAndReadsButton() {
    var parser = FrameParser()
    let frames = parser.feed(hex("89 01 02 22 01 00 00 00 00 00 00 00 00 00 00 00 08"))
    #expect(frames.count == 1)
    #expect(frames[0].button == true)
    #expect(frames[0].accel.z == 2048 / 2048)
}

@Test func tiltAngle() {
    let f = ImuFrame(gyro: .zero, accel: SIMD3(0.5, 0, 0.8660254), button: false)
    #expect(abs(f.tilt(.x) - 30) < 0.01)
    #expect(abs(f.tilt(.y)) < 0.01)
}
