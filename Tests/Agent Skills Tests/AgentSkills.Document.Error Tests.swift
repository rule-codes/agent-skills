import Agent_Skills
import Testing

@Suite
struct `AgentSkills.Document.Error Tests` {
    @Test(arguments: [
        (AgentSkills.Document.Error.compatibilityIsEmpty, "compatibility must not be empty"),
        (.compatibilityIsTooLong, "compatibility must not exceed 500 characters"),
        (.descriptionIsEmpty, "description must not be empty"),
        (.descriptionIsTooLong, "description must not exceed 1024 characters"),
        (.duplicateField("name"), "frontmatter field appears more than once: name"),
        (.invalidField("requires"), "unsupported frontmatter field: requires"),
        (.invalidFrontmatter, "frontmatter must be a closed YAML block containing known fields"),
        (.invalidName("A"), "invalid skill name: A"),
        (.mismatchedName(expected: "a", actual: "b"), "directory name a does not match skill name b"),
        (.missingField("name"), "missing frontmatter field: name"),
    ])
    func `each error says what is wrong`(_ error: AgentSkills.Document.Error, _ text: String) {
        #expect(error.description == text)
    }
}
