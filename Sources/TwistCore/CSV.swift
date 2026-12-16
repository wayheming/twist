import Foundation

/// Формат запису потоку: потрібен для підбору порогів жестів і тестів.
public enum CSV {
    public static let header = "t,gx,gy,gz,ax,ay,az,button"

    public static func line(_ s: Sample) -> String {
        let g = s.frame.gyro, a = s.frame.accel
        return String(format: "%.4f,%.2f,%.2f,%.2f,%.4f,%.4f,%.4f,%d",
                      s.t, g.x, g.y, g.z, a.x, a.y, a.z, s.frame.button ? 1 : 0)
    }
}

public final class CSVWriter {
    public let url: URL
    private let handle: FileHandle

    public init(url: URL) throws {
        self.url = url
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data((CSV.header + "\n").utf8).write(to: url)
        handle = try FileHandle(forWritingTo: url)
        handle.seekToEndOfFile()
    }

    public func append(_ s: Sample) {
        handle.write(Data((CSV.line(s) + "\n").utf8))
    }

    public func close() {
        try? handle.close()
    }
}
