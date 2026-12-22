extension AgentSkills.Document {
    public enum Error: Swift::Error, Equatable {
        case compatibilityIsEmpty
        case compatibilityIsTooLong
        case descriptionIsEmpty
        case descriptionIsTooLong
        case duplicateField(Swift::String)
        case invalidField(Swift::String)
        case invalidFrontmatter
        case invalidName(Swift::String)
        case mismatchedName(expected: Swift::String, actual: Swift::String)
        case missingField(Swift::String)
    }
}

extension AgentSkills.Document.Error: CustomStringConvertible {
    public var description: Swift::String {
        switch self {
        case .compatibilityIsEmpty:
            "compatibility must not be empty"

        case .compatibilityIsTooLong:
            "compatibility must not exceed 500 characters"

        case .descriptionIsEmpty:
            "description must not be empty"

        case .descriptionIsTooLong:
            "description must not exceed 1024 characters"

        case .duplicateField(let field):
            "frontmatter field appears more than once: \(field)"

        case .invalidField(let field):
            "unsupported frontmatter field: \(field)"

        case .invalidFrontmatter:
            "frontmatter must be a closed YAML block containing known fields"

        case .invalidName(let name):
            "invalid skill name: \(name)"

        case .mismatchedName(let expected, let actual):
            "directory name \(expected) does not match skill name \(actual)"

        case .missingField(let field):
            "missing frontmatter field: \(field)"
        }
    }
}

extension AgentSkills.Document.Error: Swift.Hashable {}
