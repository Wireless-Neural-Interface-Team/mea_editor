"""
NeuroRehab plugin - read-only starter.

Customize ATTRIBUTE_KEYS / FILE_FIELD_KEYS for your schema.
More patterns: ../dev-kit/examples/ — Reference: ../dev-kit/GUIDE.md
(read them there; never edit the dev-kit folder).

Write all user-visible text, comments, and docs in English
(see GUIDE.md - Language).

For persistent buttons (no launcher), define build_ui() instead of run() —
see ../dev-kit/examples/persistent_buttons/.

Many reads (10+ API calls): use api.invoke_batch() — see GUIDE.md — Performance.
"""

from __future__ import annotations

from neurorehab_plugin.api import PluginApi
from neurorehab_plugin.context import PluginContext, PluginRecord
from neurorehab_plugin.ui import ZONE_ENTITY_TOOLBAR, ZONE_RECORD_PANEL, PluginUi

ATTRIBUTE_KEYS: list[str] = []
FILE_FIELD_KEYS: list[str] = []


def run(api: PluginApi, context: PluginContext, ui: PluginUi) -> None:
    """Plugin entry point invoked by the host when the user runs this plugin.

    Shows a short info message for the current selection and wires up the
    "Show summary" (and, for a single row, "Row #<id>") buttons; also adds
    an "Open files." button when ``FILE_FIELD_KEYS`` is configured.
    """
    records = context.applicable_records or context.selected_records
    if not records:
        ui.show_message(
            "Plugin",
            "Select one or more rows, or adjust targeting in plugin.toml.",
        )
        return

    ui.show_info(
        f"{len(records)} row(s) - {context.entity_label_plural} - {context.username}"
    )
    ui.add_button(
        "Show summary",
        lambda: _show_summary(ui, api, records),
        zone=ZONE_ENTITY_TOOLBAR,
    )
    if len(records) == 1:
        record = records[0]
        ui.add_button(
            f"Row #{record.id}",
            lambda: _show_summary(ui, api, [record]),
            zone=ZONE_RECORD_PANEL,
        )
    if FILE_FIELD_KEYS:
        ui.add_button(
            "Open files.",
            lambda: _open_files(api, ui, records),
            zone=ZONE_ENTITY_TOOLBAR,
        )


def _show_summary(
    ui: PluginUi,
    api: PluginApi,
    records: list[PluginRecord],
) -> None:
    """Show a read-only message summarizing the given records' attributes."""
    lines: list[str] = []
    for record in records:
        lines.append(f"#{record.id} {record.display_label}")
        if ATTRIBUTE_KEYS:
            for key, value in api.get_fields(record, ATTRIBUTE_KEYS).items():
                lines.append(f"  {key}: {value!r}")
    ui.show_message("Summary (read-only)", "\n".join(lines) or "-")


def _open_files(
    api: PluginApi,
    ui: PluginUi,
    records: list[PluginRecord],
) -> None:
    """Download and open every file attached to ``FILE_FIELD_KEYS`` on the records."""
    def _download() -> list[dict]:
        return [
            row
            for _rec, row in api.list_files_for_records(records, FILE_FIELD_KEYS)
        ]

    files = ui.run_task("Downloading files.", _download)
    if not files:
        ui.show_message("Files", "No files found.")
        return
    paths = api.open_files(files)
    ui.show_message("Files", f"{len(paths)} file(s) opened.")
