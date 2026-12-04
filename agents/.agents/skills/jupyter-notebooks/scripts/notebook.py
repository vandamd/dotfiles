#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = ["nbformat>=5.10"]
# ///

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import re
import tempfile
import warnings

import nbformat
from nbformat import NotebookNode
from nbformat.warnings import MissingIDFieldWarning


CELL_TYPES = ("code", "markdown", "raw")
warnings.filterwarnings("ignore", category=MissingIDFieldWarning)


def read_notebook(path: Path) -> NotebookNode:
    if not path.is_file():
        raise SystemExit(f"Notebook not found: {path}")
    return nbformat.read(path, as_version=4)


def write_notebook(path: Path, notebook: NotebookNode) -> None:
    nbformat.validate(notebook)
    path.parent.mkdir(parents=True, exist_ok=True)
    mode = path.stat().st_mode & 0o777 if path.exists() else 0o644
    descriptor, temporary_name = tempfile.mkstemp(
        prefix=f".{path.stem}.", suffix=".ipynb", dir=path.parent
    )
    try:
        with os.fdopen(descriptor, "w", encoding="utf-8") as temporary:
            nbformat.write(notebook, temporary)
        os.chmod(temporary_name, mode)
        os.replace(temporary_name, path)
    except BaseException:
        try:
            os.unlink(temporary_name)
        except FileNotFoundError:
            pass
        raise


def source_from(arguments: argparse.Namespace) -> str:
    if arguments.source is not None:
        return arguments.source
    return arguments.source_file.read_text(encoding="utf-8")


def make_cell(cell_type: str, source: str, metadata: dict | None = None) -> NotebookNode:
    factories = {
        "code": nbformat.v4.new_code_cell,
        "markdown": nbformat.v4.new_markdown_cell,
        "raw": nbformat.v4.new_raw_cell,
    }
    return factories[cell_type](source=source, metadata=metadata or {})


def checked_index(notebook: NotebookNode, index: int, *, allow_end: bool = False) -> int:
    upper_bound = len(notebook.cells) if allow_end else len(notebook.cells) - 1
    if index < 0 or index > upper_bound:
        suffix = " (the position after the last cell is allowed)" if allow_end else ""
        raise SystemExit(f"Cell index {index} is outside 0..{upper_bound}{suffix}")
    return index


def summary(arguments: argparse.Namespace) -> None:
    notebook = read_notebook(arguments.notebook)
    size = arguments.notebook.stat().st_size / (1024 * 1024)
    print(f"{arguments.notebook}: {len(notebook.cells)} cells, {size:.2f} MiB")
    for index, cell in enumerate(notebook.cells):
        source = cell.source.strip()
        preview = next((line.strip() for line in source.splitlines() if line.strip()), "")
        if len(preview) > arguments.preview:
            preview = preview[: arguments.preview - 1] + "…"
        outputs = len(cell.get("outputs", []))
        lines = len(cell.source.splitlines())
        print(
            f"{index:>3}  {cell.cell_type:<8}  {lines:>4} lines  "
            f"{outputs:>3} outputs  {preview}"
        )


def show(arguments: argparse.Namespace) -> None:
    notebook = read_notebook(arguments.notebook)
    index = checked_index(notebook, arguments.index)
    cell = notebook.cells[index]
    print(f"# cell {index} [{cell.cell_type}]")
    print(cell.source)


def search(arguments: argparse.Namespace) -> None:
    notebook = read_notebook(arguments.notebook)
    flags = 0 if arguments.case_sensitive else re.IGNORECASE
    pattern = re.compile(arguments.pattern, flags)
    matches = 0
    for cell_index, cell in enumerate(notebook.cells):
        for line_index, line in enumerate(cell.source.splitlines(), start=1):
            if pattern.search(line):
                print(f"{cell_index}:{line_index}:{cell.cell_type}: {line.strip()}")
                matches += 1
    if matches == 0:
        raise SystemExit(1)


def outputs(arguments: argparse.Namespace) -> None:
    notebook = read_notebook(arguments.notebook)
    indices = (
        [checked_index(notebook, arguments.index)]
        if arguments.index is not None
        else range(len(notebook.cells))
    )
    for index in indices:
        cell_outputs = notebook.cells[index].get("outputs", [])
        for output_index, output in enumerate(cell_outputs):
            text = _output_text(output)
            if (
                not arguments.progress
                and output.get("output_type") == "stream"
                and "\r" in (text or "")
            ):
                continue
            if text is None:
                data = output.get("data", {})
                formats = ", ".join(sorted(data)) or output.get("output_type", "output")
                text = f"[{formats}]"
            if len(text) > arguments.max_chars:
                text = text[: arguments.max_chars - 1] + "…"
            print(f"# cell {index} output {output_index}\n{text.rstrip()}")


def _output_text(output: NotebookNode) -> str | None:
    if output.get("output_type") == "stream":
        return output.get("text", "")
    if output.get("output_type") == "error":
        return "\n".join(output.get("traceback", []))
    data = output.get("data", {})
    for mime_type in ("text/markdown", "text/plain"):
        value = data.get(mime_type)
        if value is not None:
            return "".join(value) if isinstance(value, list) else value
    return None


def replace(arguments: argparse.Namespace) -> None:
    notebook = read_notebook(arguments.notebook)
    index = checked_index(notebook, arguments.index)
    existing = notebook.cells[index]
    cell_type = arguments.cell_type or existing.cell_type
    metadata = dict(existing.metadata) if cell_type == existing.cell_type else {}
    replacement = make_cell(cell_type, source_from(arguments), metadata)
    if arguments.keep_outputs:
        if existing.cell_type != "code" or cell_type != "code":
            raise SystemExit("--keep-outputs requires an existing code cell and a code replacement")
        replacement.outputs = existing.outputs
        replacement.execution_count = existing.execution_count
    notebook.cells[index] = replacement
    write_notebook(arguments.notebook, notebook)


def insert(arguments: argparse.Namespace) -> None:
    notebook = read_notebook(arguments.notebook)
    index = checked_index(notebook, arguments.index, allow_end=True)
    notebook.cells.insert(index, make_cell(arguments.cell_type, source_from(arguments)))
    write_notebook(arguments.notebook, notebook)


def delete(arguments: argparse.Namespace) -> None:
    notebook = read_notebook(arguments.notebook)
    del notebook.cells[checked_index(notebook, arguments.index)]
    write_notebook(arguments.notebook, notebook)


def clear_outputs(notebook: NotebookNode) -> None:
    for cell in notebook.cells:
        if cell.cell_type == "code":
            cell.outputs = []
            cell.execution_count = None


def clear_outputs_command(arguments: argparse.Namespace) -> None:
    notebook = read_notebook(arguments.notebook)
    clear_outputs(notebook)
    write_notebook(arguments.notebook, notebook)


def clean(arguments: argparse.Namespace) -> None:
    notebook = read_notebook(arguments.notebook)
    clear_outputs(notebook)
    notebook.metadata.pop("widgets", None)
    for cell in notebook.cells:
        cell.metadata.pop("execution", None)
        cell.metadata.pop("collapsed", None)
        cell.metadata.pop("scrolled", None)
    write_notebook(arguments.notebook, notebook)


def compact_images(arguments: argparse.Namespace) -> None:
    notebook = read_notebook(arguments.notebook)
    removed = 0
    for cell in notebook.cells:
        for output in cell.get("outputs", []):
            data = output.get("data", {})
            if arguments.mime_type not in data:
                continue
            for mime in list(data):
                if mime.startswith("image/") and mime != arguments.mime_type:
                    del data[mime]
                    output.get("metadata", {}).pop(mime, None)
                    removed += 1
    write_notebook(arguments.notebook, notebook)
    print(f"Removed {removed} duplicate image representations; retained existing {arguments.mime_type} data")


def validate(arguments: argparse.Namespace) -> None:
    notebook = read_notebook(arguments.notebook)
    nbformat.validate(notebook)
    print(f"Valid notebook: {arguments.notebook} ({len(notebook.cells)} cells)")


def create(arguments: argparse.Namespace) -> None:
    if arguments.notebook.exists() and not arguments.force:
        raise SystemExit(f"Refusing to overwrite existing notebook: {arguments.notebook}")
    notebook = nbformat.v4.new_notebook(
        metadata={
            "kernelspec": {
                "display_name": "Python 3",
                "language": "python",
                "name": "python3",
            },
            "language_info": {"name": "python", "version": "3"},
        }
    )
    write_notebook(arguments.notebook, notebook)


def replace_all(arguments: argparse.Namespace) -> None:
    notebook = read_notebook(arguments.notebook)
    specifications = json.loads(arguments.cells.read_text(encoding="utf-8"))
    if not isinstance(specifications, list):
        raise SystemExit("Cell specification must be a JSON array")

    cells = []
    for index, specification in enumerate(specifications):
        if not isinstance(specification, dict):
            raise SystemExit(f"Cell specification {index} must be an object")
        cell_type = specification.get("type")
        if cell_type not in CELL_TYPES:
            raise SystemExit(f"Cell specification {index} has invalid type: {cell_type}")
        source = specification.get("source")
        if not isinstance(source, str):
            raise SystemExit(f"Cell specification {index} requires string source")
        metadata = specification.get("metadata", {})
        if not isinstance(metadata, dict):
            raise SystemExit(f"Cell specification {index} metadata must be an object")
        cells.append(make_cell(cell_type, source, metadata))

    notebook.cells = cells
    write_notebook(arguments.notebook, notebook)


def add_source_arguments(parser: argparse.ArgumentParser) -> None:
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--source")
    group.add_argument("--source-file", type=Path)


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Inspect and edit Jupyter notebook cells")
    subparsers = parser.add_subparsers(required=True)

    summary_parser = subparsers.add_parser("summary")
    summary_parser.add_argument("notebook", type=Path)
    summary_parser.add_argument("--preview", type=int, default=80)
    summary_parser.set_defaults(function=summary)

    show_parser = subparsers.add_parser("show")
    show_parser.add_argument("notebook", type=Path)
    show_parser.add_argument("index", type=int)
    show_parser.set_defaults(function=show)

    search_parser = subparsers.add_parser("search")
    search_parser.add_argument("notebook", type=Path)
    search_parser.add_argument("pattern")
    search_parser.add_argument("--case-sensitive", action="store_true")
    search_parser.set_defaults(function=search)

    outputs_parser = subparsers.add_parser("outputs")
    outputs_parser.add_argument("notebook", type=Path)
    outputs_parser.add_argument("index", type=int, nargs="?")
    outputs_parser.add_argument("--max-chars", type=int, default=4_000)
    outputs_parser.add_argument("--progress", action="store_true")
    outputs_parser.set_defaults(function=outputs)

    replace_parser = subparsers.add_parser("replace")
    replace_parser.add_argument("notebook", type=Path)
    replace_parser.add_argument("index", type=int)
    replace_parser.add_argument("--type", dest="cell_type", choices=CELL_TYPES)
    replace_parser.add_argument("--keep-outputs", action="store_true", help="Preserve outputs for presentation-only edits that leave results valid")
    add_source_arguments(replace_parser)
    replace_parser.set_defaults(function=replace)

    insert_parser = subparsers.add_parser("insert")
    insert_parser.add_argument("notebook", type=Path)
    insert_parser.add_argument("index", type=int)
    insert_parser.add_argument("--type", dest="cell_type", choices=CELL_TYPES, required=True)
    add_source_arguments(insert_parser)
    insert_parser.set_defaults(function=insert)

    delete_parser = subparsers.add_parser("delete")
    delete_parser.add_argument("notebook", type=Path)
    delete_parser.add_argument("index", type=int)
    delete_parser.set_defaults(function=delete)

    clear_parser = subparsers.add_parser("clear-outputs")
    clear_parser.add_argument("notebook", type=Path)
    clear_parser.set_defaults(function=clear_outputs_command)

    clean_parser = subparsers.add_parser("clean")
    clean_parser.add_argument("notebook", type=Path)
    clean_parser.set_defaults(function=clean)

    compact_parser = subparsers.add_parser("compact-images", help="Keep one existing image format per output; does not re-encode images")
    compact_parser.add_argument("notebook", type=Path)
    compact_parser.add_argument("--mime-type", choices=("image/jpeg", "image/png", "image/svg+xml", "image/webp"), required=True)
    compact_parser.set_defaults(function=compact_images)

    validate_parser = subparsers.add_parser("validate")
    validate_parser.add_argument("notebook", type=Path)
    validate_parser.set_defaults(function=validate)

    create_parser = subparsers.add_parser("create")
    create_parser.add_argument("notebook", type=Path)
    create_parser.add_argument("--force", action="store_true")
    create_parser.set_defaults(function=create)

    replace_all_parser = subparsers.add_parser("replace-all")
    replace_all_parser.add_argument("notebook", type=Path)
    replace_all_parser.add_argument("--cells", type=Path, required=True)
    replace_all_parser.set_defaults(function=replace_all)

    return parser


def main() -> None:
    arguments = build_parser().parse_args()
    arguments.function(arguments)


if __name__ == "__main__":
    main()
