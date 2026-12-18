# agent-skills

Use this package when you need to check a skill's `SKILL.md` document, in the format of the Agent Skills specification published at agentskills.io, before you load or publish it. It checks what the specification says, no more and no less. Import the `Agent Skills` product, whose types live under `AgentSkills`, after the specification's home agentskills.io. Start from `AgentSkills.Document`, and pass the skill's directory name as `expectedName`: the specification requires the name to match it.

## Laws

- The document must open with a `---` line and close its frontmatter with another `---` line. Inside, every line is a field that starts in the first column. Blank or indented lines there are refused, except in a block and in `metadata`.
- The frontmatter holds `name` and `description`, each once, and may hold `license`, `compatibility`, `metadata` and `allowed-tools`, each once. Any other field is refused.
- A scalar value is written on the field's line, with matching surrounding quotes removed, or given as a `|` block. A block's lines are indented by two spaces, which are removed, and the lines are joined with newlines. A block ends at the next field or the closing `---`.
- `metadata` is a map from string keys to string values: indented `key: value` lines below it. A key appears once.
- A name is 1 to 64 characters: lowercase letters and digits of any script, and hyphens. It doesn't start or end with a hyphen, doesn't contain `--`, and equals `expectedName`, the skill's directory name.
- The description has surrounding whitespace trimmed before it is checked and stored. It must then be non-empty and at most 1024 characters.
- `compatibility`, when given, is 1 to 500 characters.
- The body is everything after the closing `---` line, with no limit on size or content. It comes back with LF line endings.
- CRLF and lone CR line endings count as line breaks.
