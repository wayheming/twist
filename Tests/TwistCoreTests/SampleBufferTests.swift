import Foundation
import Testing
@testable import TwistCore

private func sample(_ t: Double, g: Double = 0, a: Double = 1, button: Bool = false) -> Sample {
    Sample(t: t, frame: ImuFrame(gyro: SIMD3(g, 0, 0), accel: SIMD3(0, 0, a), button: button))
}

@Test func capacityDropsOldest() {
    var b = SampleBuffer(capacity: 3)
    for t in 0..<5 { b.append(sample(Double(t))) }
    #expect(b.samples.map(\.t) == [2, 3, 4])
}

@Test func rateAndPeaks() {
    var b = SampleBuffer(capacity: 500)
    for i in 0..<104 { b.append(sample(Double(i) / 52, g: i == 100 ? 300 : 10, a: i == 30 ? 3 : 1)) }
    let now = 103.0 / 52
    #expect(b.rate(now: now) == 53)          // кадри за останню секунду включно з межею
    let p = b.peaks(since: now - 1)
    #expect(p.gyro == 300)
    #expect(p.accel == 1)                     // пік 3 g був понад секунду тому
}

@Test func csvLineAndWriter() throws {
    let s = sample(1.5, g: 12.345, a: 0.98765, button: true)
    #expect(CSV.header == "t,gx,gy,gz,ax,ay,az,button")
    #expect(CSV.line(s) == "1.5000,12.35,0.00,0.00,0.0000,0.0000,0.9877,1")

    let url = FileManager.default.temporaryDirectory.appendingPathComponent("twist-\(UUID().uuidString).csv")
    let w = try CSVWriter(url: url)
    w.append(s)
    w.close()
    #expect(try String(contentsOf: url, encoding: .utf8) == CSV.header + "\n" + CSV.line(s) + "\n")
}
