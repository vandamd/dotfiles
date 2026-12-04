---
name: ast-grep
description: Search code structurally with ast-grep patterns, relational rules, and composite rules. Use when a request depends on syntax, node kinds, nesting, ordering, arguments, or other code structure that text search cannot express.
---

# ast-grep

Use ast-grep to find code by its AST rather than its spelling.

## Workflow

1. Define the match: identify the language, search path, target node, surrounding context, variants, exclusions, and desired output.
2. Choose the simplest command:
   - `ast-grep run --pattern ... --lang ... <path>` for a direct pattern.
   - `ast-grep scan --rule <file> <path>` for relational or composite rules.
   - `ast-grep scan --inline-rules ... <path>` for a one-off YAML rule.
3. Build the rule incrementally:
   - Start with `pattern` for a direct match.
   - Add `kind` with `has`, `inside`, `precedes`, or `follows` for context.
   - Combine conditions with `all`, `any`, or `not`.
   - Set `stopBy: end` when a relational search should traverse the full direction; use a narrower boundary when that is intentional.
   - Use `$A` for one named node, `$$A` for one unnamed node, `$$$A` for multiple nodes, and `$_A` for a non-capturing match.
4. Validate on a representative snippet through `--stdin` before searching the whole codebase. If the result is wrong, simplify the rule, inspect the tree with `--debug-query=cst` or `--debug-query=ast`, and verify node kinds, metavariables, and relational boundaries.
5. Search the relevant path. Add `--json` when another command or script needs structured results. Make edits only when the user asks for them.

## Examples

Direct pattern:

```bash
ast-grep run --pattern 'console.log($ARG)' --lang javascript .
```

Relational rule in `rule.yml`:

```yaml
id: async-with-await
language: javascript
rule:
  all:
    - kind: function_declaration
    - has:
        pattern: await $EXPR
        stopBy: end
```

```bash
ast-grep scan --rule rule.yml .
```

For inline shell rules, quote the whole rule with single quotes or escape metavariable dollar signs as `\$A`.

See [references/rule_reference.md](references/rule_reference.md) for rule fields, pattern strictness, relational boundaries, and metavariable details.
