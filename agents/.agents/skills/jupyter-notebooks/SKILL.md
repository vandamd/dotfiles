---
name: jupyter-notebooks
description: Inspect, create, and edit Jupyter notebooks at cell level while preserving valid notebook structure and avoiding noisy JSON rewrites. Use for .ipynb cleanup, cell changes, output removal, or notebook generation.
---

# Jupyter Notebooks

Use `scripts/notebook.py` through `uv run` instead of editing notebook JSON by hand. It provides deterministic cell-level operations and validates every write.

## Workflow

1. Run `summary` before editing to see cell indices, types, line counts, outputs, and a source preview.
2. Use `show` for the complete source of cells that need inspection.
3. Put replacement or inserted source in a temporary file and use `replace` or `insert`. This avoids shell-escaping notebook code.
4. Use `delete`, `clear-outputs`, or `clean` only when the requested cleanup calls for them.
5. Run `validate` after edits. Compile code cells separately when Python syntax needs checking; notebook magics may need to be excluded from compilation.

The CLI writes through a temporary sibling file and replaces the target only after `nbformat` validation. It preserves notebook-level metadata unless `clean` is requested. `clean` clears code outputs and execution counts, removes transient widget metadata, and leaves kernelspec and language metadata intact.

## Commands

```bash
uv run scripts/notebook.py summary path/to/notebook.ipynb
uv run scripts/notebook.py show path/to/notebook.ipynb 2
uv run scripts/notebook.py search path/to/notebook.ipynb 'training_config'
uv run scripts/notebook.py outputs path/to/notebook.ipynb 4 --max-chars 2000
uv run scripts/notebook.py replace path/to/notebook.ipynb 2 --type code --source-file /tmp/cell.py
uv run scripts/notebook.py replace path/to/notebook.ipynb 2 --source-file /tmp/cell.py --keep-outputs
uv run scripts/notebook.py compact-images path/to/notebook.ipynb --mime-type image/jpeg
uv run scripts/notebook.py insert path/to/notebook.ipynb 3 --type markdown --source-file /tmp/cell.md
uv run scripts/notebook.py delete path/to/notebook.ipynb 4
uv run scripts/notebook.py clear-outputs path/to/notebook.ipynb
uv run scripts/notebook.py clean path/to/notebook.ipynb
uv run scripts/notebook.py validate path/to/notebook.ipynb
```

Use `create` for a new, empty Python notebook. Prefer `replace-all` with a JSON cell specification when rebuilding several cells at once; the specification is an array of objects with `type` (`code`, `markdown`, or `raw`), `source`, and optional `metadata` fields.

Do not discard useful outputs merely to make a file smaller unless the user asks for clean source notebooks or the outputs are stale. Never execute a notebook just to edit it; execution is a separate, explicit verification step.

`summary` reports file size. For authorised size cleanup, `compact-images` removes alternate image representations only where the requested format already exists; it preserves the chosen bytes and does not re-encode images. Use `--keep-outputs` only for presentation-only source changes whose existing results remain valid.

When available, use the `nbx` shell alias for this script. `summary` and `search` are the token-efficient discovery commands; only use `show` for cells whose full source is needed.
