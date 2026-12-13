#if (os(macOS) || os(Linux)) && !DEBUG
    import Agent_Skills
    import Benchmark
    import Testing

    extension Allocations {
        static let skill = """
            ---
            name: example-skill
            description: Apply when a canonical skill document is parsed.
            ---

            # Example

            The body of the skill.
            """

        // CEILING: A canonical document keeps its name inline and makes its description and its body: two allocations.
        @Test
        func `AgentSkills.Document.init(source:expectedName:) parses a canonical document`() {
            Self.record("AgentSkills.Document.init(source:expectedName:)", expected: 2) {
                do throws(AgentSkills.Document.Error) {
                    Benchmark.consume(try AgentSkills.Document(source: Self.skill, expectedName: "example-skill"))
                } catch {}
            }
        }
    }
#endif
