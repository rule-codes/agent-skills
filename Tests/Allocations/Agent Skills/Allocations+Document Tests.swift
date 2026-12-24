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

        // CEILING: rule-codes/yaml reads the front matter and makes its events and strings: 53 allocations on Linux.
        @Test
        func `AgentSkills.Document.init(source:expectedName:) parses a canonical document`() {
            Self.record("AgentSkills.Document.init(source:expectedName:)", expected: 53) {
                do throws(AgentSkills.Document.Error) {
                    Benchmark.consume(try AgentSkills.Document(source: Self.skill, expectedName: "example-skill"))
                } catch {}
            }
        }
    }
#endif
