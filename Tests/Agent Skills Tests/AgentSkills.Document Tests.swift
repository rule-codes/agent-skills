import Agent_Skills
import Testing

enum `AgentSkills.Document Tests` {}

extension `AgentSkills.Document Tests` {
    @Suite
    struct Test {
        typealias Error = AgentSkills.Document.Error

        static func parse(
            _ source: String,
            directory: String = "example-skill"
        ) throws(Error) -> AgentSkills.Document {
            try AgentSkills.Document(source: source, expectedName: directory)
        }

        static func skill(_ fields: String, body: String = "# Example\n") -> String {
            "---\nname: example-skill\n" + fields + "---\n" + body
        }

        @Suite
        struct Unit {
            @Test
            func `parses the minimal document`() throws {
                let document = try Test.parse(Test.skill("description: Apply when validating.\n"))
                #expect(document.name == "example-skill")
                #expect(document.description == "Apply when validating.")
                #expect(document.license == nil)
                #expect(document.compatibility == nil)
                #expect(document.metadata.isEmpty)
                #expect(document.allowedTools == nil)
                #expect(document.body == "# Example\n")
            }

            @Test
            func `parses a block description`() throws {
                let document = try Test.parse(
                    Test.skill("description: |\n  First line.\n  Second line.\n")
                )
                #expect(document.description == "First line.\nSecond line.")
            }

            @Test
            func `parses every optional field`() throws {
                let document = try Test.parse(
                    Test.skill(
                        """
                        description: Example.
                        license: Apache-2.0
                        compatibility: Requires git and jq
                        metadata:
                          author: example-org
                          version: "1.0"
                        allowed-tools: Bash(git:*) Read

                        """
                    )
                )
                #expect(document.license == "Apache-2.0")
                #expect(document.compatibility == "Requires git and jq")
                #expect(document.metadata == ["author": "example-org", "version": "1.0"])
                #expect(document.allowedTools == "Bash(git:*) Read")
            }

            @Test
            func `a block may be followed by another field`() throws {
                let document = try Test.parse(
                    Test.skill("description: |\n  First.\n  Second.\nlicense: MIT\n")
                )
                #expect(document.description == "First.\nSecond.")
                #expect(document.license == "MIT")
            }

            @Test
            func `accepts a body of any size, markup and none at all`() throws {
                let long = String(repeating: "line <b>\n", count: 600)
                _ = try Test.parse(Test.skill("description: Use <example> markup.\n", body: long))
                _ = try Test.parse(Test.skill("description: Example.\n", body: ""))
            }

            @Test(arguments: [
                ("description: >\n  First line.\n  Second line.\n", "First line. Second line."),
                ("description: >-\n  First line.\n  Second line.\n", "First line. Second line."),
                ("description: |-\n  First line.\n  Second line.\n", "First line.\nSecond line."),
                ("description: First line.\n  Second line.\n", "First line. Second line."),
                ("# A comment.\ndescription: Example.\n", "Example."),
            ])
            func `reads each YAML form of a description`(_ fields: String, _ expected: String) throws {
                let document = try Test.parse(Test.skill(fields))
                #expect(document.description == expected)
            }

            @Test
            func `reads a flow mapping of metadata`() throws {
                let document = try Test.parse(Test.skill("description: d\nmetadata: {author: x}\n"))
                #expect(document.metadata == ["author": "x"])
            }

            @Test
            func `an alias reads as the text of its anchor`() throws {
                let document = try Test.parse(
                    Test.skill("description: &text Example.\nlicense: *text\nmetadata:\n  *text : *text\n")
                )
                #expect(document.license == "Example.")
                #expect(document.metadata == ["Example.": "Example."])
            }

            @Test
            func `rejects an unknown field`() {
                #expect(throws: Error.invalidField("requires")) {
                    _ = try Test.parse(Test.skill("description: Example.\nrequires: another-skill\n"))
                }
            }

            @Test
            func `rejects a name that differs from its directory`() {
                #expect(throws: Error.mismatchedName(expected: "other", actual: "example-skill")) {
                    _ = try Test.parse(Test.skill("description: Example.\n"), directory: "other")
                }
            }

            @Test(arguments: ["description", "license", "compatibility", "metadata", "allowed-tools"])
            func `rejects a duplicate field`(_ field: String) {
                let value = field == "metadata" ? "\n" : " x\n"
                let fields = "description: d\n" + "\(field):" + value + "\(field):" + value
                #expect(throws: Error.duplicateField(field)) {
                    _ = try Test.parse(Test.skill(fields))
                }
            }

            @Test
            func `rejects a second name`() {
                #expect(throws: Error.duplicateField("name")) {
                    _ = try Test.parse(Test.skill("name: example-skill\ndescription: d\n"))
                }
            }

            @Test
            func `rejects a duplicate metadata key`() {
                #expect(throws: Error.duplicateField("metadata.a")) {
                    _ = try Test.parse(
                        Test.skill("description: d\nmetadata:\n  a: 1\n  a: 2\n")
                    )
                }
            }

            @Test
            func `rejects a missing required field`() {
                #expect(throws: Error.missingField("description")) {
                    _ = try Test.parse(Test.skill(""))
                }
                #expect(throws: Error.missingField("name")) {
                    _ = try Test.parse("---\ndescription: d\n---\n")
                }
            }
        }

        @Suite
        struct `Edge Case` {
            @Test(arguments: [
                "Example_Skill", "Example", "-example", "example-", "example--skill", "ex ample",
                String(repeating: "a", count: 65),
            ])
            func `rejects an invalid name`(_ name: String) {
                #expect(throws: Error.invalidName(name)) {
                    _ = try Test.parse(
                        "---\nname: \(name)\ndescription: d\n---\n",
                        directory: name
                    )
                }
            }

            @Test(arguments: ["a", "example-skill", "a1-b2", "données", String(repeating: "a", count: 64)])
            func `accepts a valid name`(_ name: String) throws {
                _ = try Test.parse("---\nname: \(name)\ndescription: d\n---\n", directory: name)
            }

            @Test
            func `a document that ends at its closing line has an empty body`() throws {
                let document = try Test.parse("---\nname: example-skill\ndescription: d\n---")
                #expect(document.body.isEmpty)
            }

            @Test
            func `counts description characters, not bytes`() throws {
                let fits = String(repeating: "é", count: 1_024)
                _ = try Test.parse(Test.skill("description: \(fits)\n"))
                let over = String(repeating: "x", count: 1_025)
                #expect(throws: Error.descriptionIsTooLong) {
                    _ = try Test.parse(Test.skill("description: \(over)\n"))
                }
            }

            @Test
            func `a whitespace-only description is empty`() {
                #expect(throws: Error.descriptionIsEmpty) {
                    _ = try Test.parse(Test.skill("description: |\n   \n"))
                }
            }

            @Test
            func `compatibility holds 1 to 500 characters`() throws {
                _ = try Test.parse(
                    Test.skill("description: d\ncompatibility: \(String(repeating: "x", count: 500))\n")
                )
                #expect(throws: Error.compatibilityIsTooLong) {
                    _ = try Test.parse(
                        Test.skill("description: d\ncompatibility: \(String(repeating: "x", count: 501))\n")
                    )
                }
                #expect(throws: Error.compatibilityIsEmpty) {
                    _ = try Test.parse(Test.skill("description: d\ncompatibility: |\n  \n"))
                }
            }

            @Test(arguments: [
                "name: example-skill\ndescription: d\n---\n# Example",
                "---\nname example-skill\ndescription: d\n---\n# Example",
                "---\n name: example-skill\ndescription: d\n---\n# Example",
                "---\nname:\ndescription: d\n---\n# Example",
                "---\nname: example-skill\ndescription: d\n# Example",
                "---\nname: example-skill\ndescription: d\nmetadata: x\n---\n",
                "---\nname: example-skill\ndescription: d\nmetadata:\n  : x\n---\n",
            ])
            func `malformed frontmatter is rejected`(_ source: String) {
                #expect(throws: Error.invalidFrontmatter) { _ = try Test.parse(source) }
            }

            @Test(arguments: [
                "---\n- name\n---\n",
                "---\n[name]: example-skill\n---\n",
                "---\nname: [example-skill]\n---\n",
                "---\nname: \"example-skill\n---\n",
                "---\nname: example-skill\ndescription: d\n...\n--- \nlicense: x\n---\n",
                "---\nname: example-skill\ndescription: d\nmetadata: [x]\n---\n",
                "---\nname: example-skill\ndescription: d\nmetadata:\n  a: [x]\n---\n",
                "---\nname: example-skill\ndescription: d\nmetadata:\n  [a]: x\n---\n",
                "",
                "---",
            ])
            func `frontmatter that is not one mapping of texts is rejected`(_ source: String) {
                #expect(throws: Error.invalidFrontmatter) { _ = try Test.parse(source) }
            }

            @Test(arguments: ["---\n---\n", "---\n# A comment.\n---\n"])
            func `frontmatter without a field misses its name`(_ source: String) {
                #expect(throws: Error.missingField("name")) { _ = try Test.parse(source) }
            }

            @Test
            func `an empty text is a field when it is quoted`() throws {
                let document = try Test.parse(
                    Test.skill("description: d\nlicense: ''\nmetadata:\n  '': x\n")
                )
                #expect(document.license?.isEmpty == true)
                #expect(document.metadata == ["": "x"])
            }

            @Test
            func `a description keeps no whitespace at its ends`() throws {
                let document = try Test.parse(
                    Test.skill("description: \" \\t\\n\\rAn example.\\r\\n \"\n")
                )
                #expect(document.description == "An example.")
            }

            @Test
            func `normalizes CR line endings`() throws {
                let document = try Test.parse(
                    "---\rname: example-skill\rdescription: d\r---\r# Example\r\rText"
                )
                #expect(document.body == "# Example\n\nText")
            }

            @Test
            func `normalizes a body of empty CRLF lines`() throws {
                let document = try Test.parse(Test.skill("description: d\n", body: "\r\n\r\n"))
                #expect(document.body == "\n\n")
            }

            @Test
            func `normalizes CRLF line endings`() throws {
                let document = try Test.parse(
                    "---\r\nname: example-skill\r\ndescription: Example.\r\n---\r\n# Example\r\n"
                )
                #expect(document.body == "# Example\n")
            }
        }
    }
}
