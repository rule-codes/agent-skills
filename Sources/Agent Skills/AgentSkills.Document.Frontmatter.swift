import YAML

extension AgentSkills.Document {
    struct Frontmatter {
        private(set) var name: Swift::String?
        private(set) var description: Swift::String?
        private(set) var license: Swift::String?
        private(set) var compatibility: Swift::String?
        private(set) var metadata: [Swift::String: Swift::String]?
        private(set) var allowedTools: Swift::String?

        init(_ text: Swift::String) throws(AgentSkills.Document.Error) {
            let stream: YAML.Serialization.Stream
            do throws(YAML.Parse.Error) {
                stream = try YAML.Parse.events(text)
            } catch {
                throw .invalidFrontmatter
            }
            var cursor = Cursor(stream)
            guard case .streamStart = cursor.next() else { throw .invalidFrontmatter }
            switch cursor.next() {
            case .streamEnd:
                return

            case .documentStart:
                break

            default:
                throw .invalidFrontmatter
            }
            guard case .mappingStart = cursor.next() else { throw .invalidFrontmatter }
            while true {
                let event = cursor.next()
                if case .mappingEnd = event { break }
                guard case .scalar(let key, _, _, _, _) = event else { throw .invalidFrontmatter }
                try read(key, from: &cursor)
            }
            guard
                case .documentEnd = cursor.next(),
                case .streamEnd = cursor.next()
            else {
                throw .invalidFrontmatter
            }
        }
    }
}

extension AgentSkills.Document.Frontmatter {
    private mutating func read(
        _ key: Swift::String,
        from cursor: inout AgentSkills.Document.Cursor
    ) throws(AgentSkills.Document.Error) {
        switch key {
        case "name":
            guard name == nil else { throw .duplicateField(key) }
            name = try cursor.text()

        case "description":
            guard description == nil else { throw .duplicateField(key) }
            description = try cursor.text()

        case "license":
            guard license == nil else { throw .duplicateField(key) }
            license = try cursor.text()

        case "compatibility":
            guard compatibility == nil else { throw .duplicateField(key) }
            compatibility = try cursor.text()

        case "allowed-tools":
            guard allowedTools == nil else { throw .duplicateField(key) }
            allowedTools = try cursor.text()

        case "metadata":
            guard metadata == nil else { throw .duplicateField(key) }
            metadata = try cursor.metadata()

        default:
            throw .invalidField(key)
        }
    }
}
