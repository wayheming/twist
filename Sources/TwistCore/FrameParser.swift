/// Склеює notify-шматки (по 20 Б, межі довільні) і дістає кадри IMU.
/// `0x22` — кадр 14 Б, `0x21` — «готовність» 5 Б, решта пропускається побайтово.
public struct FrameParser {
    private var buffer: [UInt8] = []

    public init() {}

    public mutating func feed<S: Sequence>(_ bytes: S) -> [ImuFrame] where S.Element == UInt8 {
        buffer.append(contentsOf: bytes)
        var frames: [ImuFrame] = []
        var i = 0
        scan: while i < buffer.count {
            switch buffer[i] {
            case 0x22:
                guard buffer.count - i >= 14 else { break scan }
                frames.append(Self.decode(buffer[i..<i + 14]))
                i += 14
            case 0x21:
                guard buffer.count - i >= 5 else { break scan }
                i += 5
            default:
                // ponytail: довжина повідомлень 89/8a невідома — пропускаємо побайтово;
                // якщо всередині трапиться 0x22, буде один хибний кадр. Знати довжини — тоді пропускати цілими.
                i += 1
            }
        }
        buffer.removeFirst(i)
        return frames
    }

    static func decode(_ b: ArraySlice<UInt8>) -> ImuFrame {
        let s = b.startIndex
        func i16(_ o: Int) -> Double {
            Double(Int16(bitPattern: UInt16(b[s + o]) | UInt16(b[s + o + 1]) << 8))
        }
        return ImuFrame(
            gyro: SIMD3(i16(2), i16(4), i16(6)) / TrikiProtocol.gyroLSB,
            accel: SIMD3(i16(8), i16(10), i16(12)) / TrikiProtocol.accelLSB,
            button: b[s + 1] & 1 == 1
        )
    }
}
