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
            guard lines.next() == "---" else {
                throw .invalidFrontmatter
            }

            var name: Substring?
            var description: Substring?
            var license: Substring?
            var compatibility: Substring?
            var allowedTools: Substring?
            var metadata: [Swift::String: Swift::String]?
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
                let value = Self.trimmingHorizontalWhitespace(
                    current[current.index(after: separator)...]
                )
                switch key {
                case "name", "description", "license", "compatibility", "allowed-tools":
                    let field: Substring
                    if value == "|" {
                        var block = ""
                        var first = true
                        line = lines.next()
                        while let continuation = line, continuation != "---" {
                            if !continuation.isEmpty, !Self.startsWithWhitespace(continuation) {
                                break
                            }
                            guard continuation.isEmpty || continuation.hasPrefix("  ") else {
                                throw .invalidFrontmatter
                            }
                            if !first { block.append("\n") }
                            first = false
                            block.append(contentsOf: continuation.dropFirst(2))
                            line = lines.next()
                        }
                        field = Substring(block)
                    } else {
                        guard !value.isEmpty else {
                            throw .invalidFrontmatter
                        }
                        field = Self.unquoting(value)
                        line = lines.next()
                    }
                    switch key {
                    case "name":
                        guard name == nil else { throw .duplicateField("name") }
                        name = field

                    case "description":
                        guard description == nil else { throw .duplicateField("description") }
                        description = field

                    case "license":
                        guard license == nil else { throw .duplicateField("license") }
                        license = field

                    case "compatibility":
                        guard compatibility == nil else { throw .duplicateField("compatibility") }
                        compatibility = field

                    default:
                        guard allowedTools == nil else { throw .duplicateField("allowed-tools") }
                        allowedTools = field
                    }

                case "metadata":
                    guard value.isEmpty else { throw .invalidFrontmatter }
                    guard metadata == nil else { throw .duplicateField("metadata") }
                    var entries: [Swift::String: Swift::String] = [:]
                    line = lines.next()
                    while let entry = line, entry != "---" {
                        if entry.isEmpty {
                            line = lines.next()
                            continue
                        }
                        guard Self.startsWithWhitespace(entry) else { break }
                        let trimmed = Self.trimmingHorizontalWhitespace(entry)
                        guard
                            let colon = trimmed.firstIndex(of: ":"),
                            colon != trimmed.startIndex
                        else {
                            throw .invalidFrontmatter
                        }
                        let entryKey = Swift::String(
                            Self.unquoting(
                                Self.trimmingHorizontalWhitespace(trimmed[..<colon])
                            )
                        )
                        let entryValue = Swift::String(
                            Self.unquoting(
                                Self.trimmingHorizontalWhitespace(
                                    trimmed[trimmed.index(after: colon)...]
                                )
                            )
                        )
                        guard entries.updateValue(entryValue, forKey: entryKey) == nil else {
                            throw .duplicateField("metadata.\(entryKey)")
                        }
                        line = lines.next()
                    }
                    metadata = entries

                default:
                    throw .invalidField(Swift::String(key))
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
            if name != expectedName {
                throw .mismatchedName(expected: expectedName, actual: Swift::String(name))
            }

            let normalizedDescription = Self.trimmingWhitespace(description)
            guard !normalizedDescription.isEmpty else {
                throw .descriptionIsEmpty
            }
            guard normalizedDescription.count <= 1_024 else {
                throw .descriptionIsTooLong
            }
            if let compatibility {
                guard !Self.trimmingWhitespace(compatibility).isEmpty else {
                    throw .compatibilityIsEmpty
                }
                guard compatibility.count <= 500 else {
                    throw .compatibilityIsTooLong
                }
            }

            let rest = lines.start.map { source[$0...] } ?? ""
            self.name = Swift::String(name)
            self.description = Swift::String(normalizedDescription)
            self.license = license.map { Swift::String($0) }
            self.compatibility = compatibility.map { Swift::String($0) }
            self.metadata = metadata ?? [:]
            self.allowedTools = allowedTools.map { Swift::String($0) }
            self.body = Self.body(rest)
        }
    }
}

extension AgentSkills.Document {
    private static func unquoting(_ value: Substring) -> Substring {
        guard
            value.count >= 2,
            let first = value.first,
            first == "\"" || first == "'",
            value.last == first
        else {
            return value
        }
        return value.dropFirst().dropLast()
    }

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
