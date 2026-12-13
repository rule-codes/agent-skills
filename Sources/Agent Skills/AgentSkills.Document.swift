extension AgentSkills {
    public struct Document: Equatable, Sendable {
        public let name: Swift::String
        public let description: Swift::String
        public let body: Swift::String

        public init(
            source: Swift::String,
            expectedName: Swift::String? = nil
        ) throws(Error) {
            let lineCount = Lines.count(in: source[...])
            guard lineCount <= Self.maximumLineCount else {
                throw .tooManyLines(
                    actual: lineCount,
                    maximum: Self.maximumLineCount
                )
            }

            var lines = Lines(source[...])
            guard lines.next() == "---" else {
                throw .invalidFrontmatter
            }

            var name: Substring?
            var description: Substring?
            var closed = false
            var line = lines.next()
            while let current = line {
                if current == "---" {
                    closed = true
                    break
                }
                guard
                    !current.isEmpty,
                    !Self.startsWithWhitespace(current),
                    let separator = current.firstIndex(of: ":")
                else {
                    throw .invalidFrontmatter
                }

                let key = current[..<separator]
                guard key == "name" || key == "description" else {
                    throw .invalidField(Swift::String(key))
                }
                guard (key == "name" ? name : description) == nil else {
                    throw .duplicateField(Swift::String(key))
                }

                let value = Self.trimmingHorizontalWhitespace(
                    current[current.index(after: separator)...]
                )
                let field: Substring
                if value == "|" {
                    var block = ""
                    var first = true
                    line = lines.next()
                    while let continuation = line, continuation != "---" {
                        guard continuation.isEmpty || continuation.hasPrefix("  ") else {
                            throw .invalidFrontmatter
                        }
                        if !first { block.append("\n") }
                        first = false
                        block.append(contentsOf: continuation.dropFirst(2))
                        line = lines.next()
                    }
                    field = block[...]
                } else {
                    guard !value.isEmpty else {
                        throw .invalidFrontmatter
                    }
                    field = value
                    line = lines.next()
                }
                if key == "name" {
                    name = field
                } else {
                    description = field
                }
            }

            guard closed else {
                throw .invalidFrontmatter
            }
            guard let name else {
                throw .missingField("name")
            }
            guard let description else {
                throw .missingField("description")
            }
            guard Self.isValid(name: name) else {
                throw .invalidName(Swift::String(name))
            }
            if let expectedName, name != expectedName {
                throw .mismatchedName(expected: expectedName, actual: Swift::String(name))
            }

            let normalizedDescription = Self.trimmingWhitespace(description)
            guard !normalizedDescription.isEmpty else {
                throw .descriptionIsEmpty
            }
            guard normalizedDescription.utf8.count <= 1_024 else {
                throw .descriptionIsTooLong
            }
            guard
                !normalizedDescription.contains("<"),
                !normalizedDescription.contains(">")
            else {
                throw .descriptionContainsMarkup
            }

            let rest = lines.start.map { source[$0...] } ?? ""
            guard !rest.allSatisfy(Self.isWhitespace) else {
                throw .emptyBody
            }

            self.name = Swift::String(name)
            self.description = Swift::String(normalizedDescription)
            self.body = Self.body(rest)
        }
    }
}

extension AgentSkills.Document {
    private static let maximumLineCount = 500

    private static func startsWithWhitespace(_ value: Substring) -> Swift::Bool {
        guard let first = value.first else { return false }
        return first == " " || first == "\t"
    }

    private static func trimmingHorizontalWhitespace(
        _ value: Substring
    ) -> Substring {
        var start = value.startIndex
        var end = value.endIndex
        while start != end, value[start] == " " || value[start] == "\t" {
            start = value.index(after: start)
        }
        while start != end {
            let preceding = value.index(before: end)
            guard value[preceding] == " " || value[preceding] == "\t" else {
                break
            }
            end = preceding
        }
        return value[start..<end]
    }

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

    private static func isValid(name: Substring) -> Swift::Bool {
        guard
            (1...64).contains(name.utf8.count),
            name.first != "-",
            name.last != "-"
        else {
            return false
        }
        return name.utf8.allSatisfy { byte in
            (97...122).contains(byte)
                || (48...57).contains(byte)
                || byte == 45
        }
    }
}
