extension AgentSkills.Document {
    struct Lines: IteratorProtocol {
        private(set) var rest: Substring?

        init(_ text: Substring) {
            self.rest = text
        }
    }
}

extension AgentSkills.Document.Lines {
    mutating func next() -> Substring? {
        guard let rest else { return nil }
        let tail = rest.drop { !Self.isBreak($0) }
        let line = Self.text(from: rest, to: tail)
        self.rest = tail.isEmpty ? nil : tail.dropFirst()
        return line
    }

    static func text(from rest: Substring, to tail: Substring) -> Substring {
        rest[..<tail.startIndex]
    }

    static func isBreak(_ character: Swift::Character) -> Swift::Bool {
        character == "\n" || character == "\r\n" || character == "\r"
    }
}
