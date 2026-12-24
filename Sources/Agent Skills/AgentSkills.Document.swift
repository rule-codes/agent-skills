extension AgentSkills {
    public struct Document: Equatable, Sendable {
        public let name: Swift::String
        public let description: Swift::String
        public let license: Swift::String?
        public let compatibility: Swift::String?
        public let metadata: [Swift::String: Swift::String]
        public let allowedTools: Swift::String?
        public let body: Swift::String

        public init(
            source: Swift::String,
            expectedName: Swift::String
        ) throws(Error) {
            var lines = Lines(Substring(source))
            guard lines.next() == "---", let opened = lines.start else {
                throw .invalidFrontmatter
            }

            var closed: Swift::String.Index?
            while let start = lines.start, let line = lines.next() {
                if line == "---" {
                    closed = start
                    break
                }
            }
            guard let closed else {
                throw .invalidFrontmatter
            }

            let frontmatter = try Frontmatter(Swift::String(source[opened..<closed]))
            let name = frontmatter.name
            let description = frontmatter.description
            let compatibility = frontmatter.compatibility

            guard let name else {
                throw .missingField("name")
            }
            guard let description else {
                throw .missingField("description")
            }
            guard Self.isValid(name: name) else {
                throw .invalidName(name)
            }
            if name != expectedName {
                throw .mismatchedName(expected: expectedName, actual: name)
            }

            let normalizedDescription = Self.trimmingWhitespace(Substring(description))
            guard !normalizedDescription.isEmpty else {
                throw .descriptionIsEmpty
            }
            guard normalizedDescription.count <= 1_024 else {
                throw .descriptionIsTooLong
            }
            if let compatibility {
                guard !Self.trimmingWhitespace(Substring(compatibility)).isEmpty else {
                    throw .compatibilityIsEmpty
                }
                guard compatibility.count <= 500 else {
                    throw .compatibilityIsTooLong
                }
            }

            let rest = lines.start.map { source[$0...] } ?? ""
            self.name = name
            self.description = Swift::String(normalizedDescription)
            self.license = frontmatter.license
            self.compatibility = compatibility
            self.metadata = frontmatter.metadata ?? [:]
            self.allowedTools = frontmatter.allowedTools
            self.body = Self.body(rest)
        }
    }
}

extension AgentSkills.Document {
    private static func trimmingWhitespace(
        _ value: Substring
    ) -> Substring {
        var start = value.startIndex
        var end = value.endIndex
        while start != end, isWhitespace(value[start]) {
            start = value.index(after: start)
        }
        while start != end {
            let preceding = value.index(before: end)
            guard isWhitespace(value[preceding]) else { break }
            end = preceding
        }
        return value[start..<end]
    }

    private static func body(_ rest: Substring) -> Swift::String {
        guard rest.contains(where: { $0 == "\r\n" || $0 == "\r" }) else {
            return Swift::String(rest)
        }
        var body = ""
        var lines = Lines(rest)
        var first = true
        while let line = lines.next() {
            if !first { body.append("\n") }
            first = false
            body.append(contentsOf: line)
        }
        return body
    }

    private static func isWhitespace(_ character: Swift::Character) -> Swift::Bool {
        character == " "
            || character == "\t"
            || character == "\n"
            || character == "\r"
            || character == "\r\n"
    }

    private static func isValid(name: Swift::String) -> Swift::Bool {
        guard
            (1...64).contains(name.count),
            name.first != "-",
            name.last != "-",
            !name.contains("--")
        else {
            return false
        }
        return name.unicodeScalars.allSatisfy { scalar in
            scalar == "-"
                || scalar.properties.generalCategory == .lowercaseLetter
                || scalar.properties.generalCategory == .decimalNumber
        }
    }
}

extension AgentSkills.Document: Swift.Hashable {}
