import YAML

extension AgentSkills.Document {
    struct Cursor: IteratorProtocol {
        private var events: IndexingIterator<[YAML.Serialization.Event]>
        private var anchored: [YAML.Serialization.Anchor: YAML.Serialization.Event] = [:]

        init(_ stream: YAML.Serialization.Stream) {
            self.events = stream.events.makeIterator()
        }
    }
}

extension AgentSkills.Document.Cursor {
    mutating func next() -> YAML.Serialization.Event? {
        let event = events.next()
        switch event {
        case .scalar(_, let anchor?, _, _, _):
            anchored[anchor] = event
            return event

        case .alias(let anchor, _):
            return anchored[anchor]

        default:
            return event
        }
    }

    mutating func text() throws(AgentSkills.Document.Error) -> Swift::String {
        guard
            case .scalar(let content, _, _, let style, _) = next(),
            style != .plain || !content.isEmpty
        else {
            throw .invalidFrontmatter
        }
        return content
    }

    mutating func metadata() throws(AgentSkills.Document.Error) -> [Swift::String: Swift::String] {
        switch next() {
        case .scalar(let content, _, _, .plain, _) where content.isEmpty:
            return [:]

        case .mappingStart:
            break

        default:
            throw .invalidFrontmatter
        }
        var entries: [Swift::String: Swift::String] = [:]
        while true {
            let event = next()
            if case .mappingEnd = event { return entries }
            guard
                case .scalar(let key, _, _, let style, _) = event,
                style != .plain || !key.isEmpty,
                case .scalar(let value, _, _, _, _) = next()
            else {
                throw .invalidFrontmatter
            }
            guard entries.updateValue(value, forKey: key) == nil else {
                throw .duplicateField("metadata.\(key)")
            }
        }
    }
}
