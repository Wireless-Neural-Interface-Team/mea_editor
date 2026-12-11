# Examples

Each folder is a **complete mini-plugin**. Never edit or run an example in
place — `dev-kit/` is read only. To try one:

1. Copy `plugin.toml` and `main.py` (and extra files) into **your plugin
   folder** (next to `dev-kit/`, named after your plugin id), or
2. Copy the whole example folder **next to `dev-kit/`**, rename it to a plugin
   id, set the same `id` in its `plugin.toml`, and run `..\dev-kit\setup-dev.ps1`
   from it.

Then `..\dev-kit\prepare-publish.ps1` from the plugin folder and **Import plugin
to database…** with its `publish/`. Each example includes `version = "1.0.0"` in
`plugin.toml` (bump it when publishing a new catalog release).

| Folder | Pattern | Key manifest fields |
|--------|---------|---------------------|
| [home_buttons](home_buttons/) | Persistent Home-tab buttons | `placement = home`, `build_ui()`, `ZONE_HOME` |
| [standalone_gui](standalone_gui/) | PyQt window without selection | `selection_mode = optional`, `launch_script`, `configure_push_button` |
| [on_select_panel](on_select_panel/) | Auto Information button | `run_trigger = on_select`, `placement = record_panel` |
| [persistent_buttons](persistent_buttons/) | Always-visible buttons | `build_ui()`; see `selection_ui` in GUIDE |
| [worker_window](worker_window/) | Custom Qt in worker + reusable window | `build_ui()` + `open_window()` + `window_builder_is_alive()` |
| [scope_targeting](scope_targeting/) | Tables + sub-types + fields | `entity_keys`, `[[plugin.when]]` |
| [outgoing_references](outgoing_references/) | Read referenced MEA from Experience | `list_outgoing_reference_records`, `run_task` |
| [useless_website](useless_website/) | Embedded browser on The Useless Web | `launch_script`, `QWebEngineView`, `selection_mode = optional` |
| [form_file_assist](form_file_assist/) | Fill Add/Edit draft fields after Browse on a File | `on_file_chosen`, `suggested_values` |
| [form_change_watch](form_change_watch/) | Receive the Add/Edit draft after every user edit | `on_form_changed`, `suggested_values` |

The **starter** (`../templates/starter/`, copied into your plugin folder by
**Download dev-kit…** or `new-plugin`) is the default read-only manual button
plugin — the simplest starting point.

**Language:** keep example code and any UI you copy in **English** (see
[GUIDE.md — Language](../GUIDE.md#language-english-only)).

### Performance tip

If your plugin loads data for many rows or references, use **`api.invoke_batch()`**
(see [GUIDE.md](../GUIDE.md#performance--many-api-calls)) inside **`ui.run_task()`**
rather than dozens of separate API calls in a loop.
