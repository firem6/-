import Foundation

public enum ULID {
    private static let alphabet = Array("0123456789ABCDEFGHJKMNPQRSTVWXYZ")

    public static func generate(now: Date = Date()) -> String {
        let timestamp = UInt64(now.timeIntervalSince1970 * 1000)
        var chars = [Character](repeating: "0", count: 26)

        var ts = timestamp
        for i in stride(from: 9, through: 0, by: -1) {
            chars[i] = alphabet[Int(ts % 32)]
            ts /= 32
        }

        var rng = SystemRandomNumberGenerator()
        for i in 10..<26 {
            chars[i] = alphabet[Int(rng.next() % 32)]
        }
        return String(chars)
    }
}
