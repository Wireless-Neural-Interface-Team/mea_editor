"""Receive the open Add/Edit draft after every user edit.

The host calls ``on_form_changed`` shortly after the user stops typing or
clicking in the form, with the whole draft and the keys that changed. Return
``suggested_values`` to fill other fields. Nothing is written to the database
until the user confirms Add / Update.
"""

from __future__ import annotations

import sys
from typing import Any

from neurorehab_plugin import PluginApi, PluginContext, PluginUi


def on_form_changed(
    api: PluginApi,
    context: PluginContext,
    ui: PluginUi,
    *,
    changed_fields: list[str],
    draft: dict[str, Any],
    draft_displays: dict[str, Any] | None = None,
    variant_id: int | None,
    form_mode: str,
) -> dict[str, Any] | None:
    """Log each draft change; mirror ``name`` into ``notes`` while it is empty.

    Runs on the UI's critical path: keep it fast. ``ui`` host emit is
    disabled for this op and ``api`` remains read-only. User / Reference
    draft values are ``{id, label}``; ``draft_displays`` holds related labels.
    """
    del api, context, ui, draft_displays
    # stderr lands in .plugin_worker.log next to the plugin.
    print(
        f"[{form_mode}] variant={variant_id} changed={changed_fields}",
        file=sys.stderr,
        flush=True,
    )
    if "name" in changed_fields and not draft.get("notes"):
        name = str(draft.get("name") or "").strip()
        if name:
            return {"suggested_values": {"notes": f"Draft for {name}"}}
    return None


def run(api: PluginApi, context: PluginContext, ui: PluginUi) -> None:
    """Optional manual launcher explaining the live-draft behaviour."""
    del api, context
    ui.show_message(
        "Form change watch",
        "Open Add or Edit and change any field: on_form_changed() receives "
        "the draft and the changed field keys. Nothing is saved until you "
        "confirm the form.",
    )
