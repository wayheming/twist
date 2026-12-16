/// Що сталося після дії — для попапа і журналу.
struct Feedback {
    let symbol: String   // SF Symbol
    let text: String
    var level: Double? = nil   // 0…1 для гучності/яскравості
    var warning = false

    static func warn(_ text: String) -> Feedback {
        Feedback(symbol: "exclamationmark.triangle.fill", text: text, warning: true)
    }
}
