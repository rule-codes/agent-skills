extension AgentSkills.Document {
    struct Lines: IteratorProtocol {
        let text: Substring
        private(set) var start: Swift::String.Index?

        init(_ text: Substring) {
            self.text = text
            self.start = text.startIndex
        }
    }
}

extension AgentSkills.Document.Lines {
    mutating func next() -> Substring? {
        guard let start else { return nil }
        guard let end = text[start...].firstIndex(where: Self.isBreak) else {
            self.start = nil
            return text[start...]
        }
        self.start = text.index(after: end)
        return text[start..<end]
    }

    static func count(in text: Substring) -> Swift::Int {
        let breaks = text.count(where: isBreak)
        return text.last.map(isBreak) == false ? breaks + 1 : breaks
    }

    static func isBreak(_ character: Swift::Character) -> Swift::Bool {
        character == "\n" || character == "\r\n" || character == "\r"
    }
}
