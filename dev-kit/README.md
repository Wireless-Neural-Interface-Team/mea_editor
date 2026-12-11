# NeuroRehab plugin dev kit

All-in-one project to build **read-only** NeuroRehab database plugins: embedded SDK,
starter code, and copy-paste examples.

> **Rule: never modify this `dev-kit/` folder.** Do not edit, add, or delete
> anything in it. Develop each plugin in **its own folder next to `dev-kit/`**
> (same parent folder), named after the plugin id — for example
> `Documents/dev-kit/` + `Documents/mea_viewer/`. Run the kit scripts from the
> plugin folder (`..\dev-kit\setup-dev.ps1`); they write only there and refuse
> a plugin inside `dev-kit/`. After `prepare-publish`, import the plugin's
> `publish/` into the database. To update the kit, replace this whole folder.

**Kit — 2026-12-11** — aligned with NeuroRehab client **1.3.0** / server **1.3.0**.
macOS is fully supported: `../dev-kit/setup-dev.sh`, `../dev-kit/smoke-worker.sh`,
`../dev-kit/prepare-publish.sh` (run from the plugin folder); plugins that open dialogs need `PySide6` in
`requirements.txt` (the packaged Mac app does not lend its own Qt).
Host UI responsiveness for Manage subtypes / Manage actions is a desktop
change only; the plugin API and security model are unchanged. Tables can
carry their own automatic actions (`entity_def.config` may list
`automation_rules`; plugins can read but never save them). Reference values in `record.data` are converted with the record's own subtype
first (keys shared by several subtypes are converted once); a single reference
to a purged row is `None`. Related-row lookup is a server index (`entity_record_reference`); the plugin
API is unchanged. `open_file` / `save_file_to_temp` always download a new local file.
A previous copy of the same storage key is not reused.
`find_files` looks up a file in one request. `folder_tree` and the
multi-field list helpers use one batched call.
Rich-text images live on the NAS (`file_kind=rich_image`); File attributes
can show image thumbnails. Schema UX: defaults, uniqueness rules, Combo
fields, column filters, broader type migration, Manage actions, and an
optional plugin **form file suggest** hook (`examples/form_file_assist`).
`folder_tree` returns the folder-attribute tree the record panel shows
(read-only). `field_key_for_label` raises `ValueError` when several
attributes share a label unless `variant=` is passed. Duplicate file or
folder display names stay in the tree; open the file dict (`id`).
Inventory lists Table / Row ID / Subtype / Label (filter via column
headers, including Table). Search covers every visible attribute and adds
a column per match (black cell = attribute absent). Information shows the
selected row the same way as its table. **Open in table** replaces Edit,
Duplicate, and Actions preview on Inventory. Home retention has three
windows (Records / File versions / Schema trash).
Plugins run on table tabs and Home; they never attach to the **Inventory**
tab. Reference / Multi-reference attributes may target the **current table**
(self-reference) and its subtypes. Manage subtypes / Tables Sub-types panels
list subtypes by **Name** / **Label** (technical `variant_key` is not shown). Desktop
spreadsheet **Export…** / **Import…** (create table, create subtype, existing
subtype ≤50 rows) with File/Folder path upload; scalar attribute **type
migration** (Text/Number/Date/Time/Boolean + lists ↔ text/number) when all
values convert.
Reference Display fields may include Specific-subtype attributes when the
reference is subtype-restricted. Plugins stay **read-only** end-to-end (SDK +
server whitelist of **25** ops; no purge/CRUD/team writes). Worker subprocess stdin
guard — omitted stdin → `DEVNULL`, `plugin_popen` / `plugin_run`; plugin
**package versioning**: required `version` in `plugin.toml`, side-by-side
`id@version` installs; host stays interactive during plugin IPC — see GUIDE
Host responsiveness; concurrent plugin launches; shared automation rule-value
codec; unified exceptions / batch limit / display quotes; `form_layout` +
spreadsheet column-map public API; homogenized Home purge summary vs audit
`PURGE` details; English config/docs; `preferences` router documented;
English-only MEA sample manifest; `selection_ui` for faster row-select plugin
refresh; plugin local ids + Home `entity_keys`; CSV import encodings + trailing
empty columns; macOS update hardening; homogenized retention purge stats
without fake audit-deletion counters; bootstrap schema without `file_blob`;
in-app packaged client updates from Home; sha256-checked release zips;
finished retention purges recorded in the Audit log as `PURGE`; configurable
daily purge time on Home, default 23:59; Team ID / Role / Permissions columns
visible to administrators only; side-by-side plugin buttons fill the group-box
width equally; plugin group-box buttons can sit side by side or stacked via
`new_row`; toolbar launchers stay visible with `selection_mode = optional`;
`dev-kit/` is never modified, each plugin lives in its own folder next to it; incremental
Audit log fetch; background tab preload; audit log kept permanently by
retention purge; always-on `client.log` next to the program; script launch log
under `cache/<id>@<version>/`; English-only plugin authoring.

Target Python **3.11.7** (same as the NeuroRehab client). No system Python required.

**Language:** write **all** plugin text in **English** — `plugin.toml` name/description,
UI labels, messages, comments, and docstrings. See [GUIDE.md — Language](GUIDE.md#language-english-only).

**Host access:** NeuroRehab must stay usable while your plugin runs. Keep
`build_ui()` fast; put heavy work in button callbacks / `run_task` /
`open_window`. See [GUIDE.md — Host responsiveness](GUIDE.md#host-responsiveness-must).

---

## Quick start

1. **Get the kit** — **Plugins → Download dev-kit…**
   - Enter the **plugin id** (`mea_viewer`).
   - Choose a parent folder (e.g. Documents). You get two folders side by side:

```
Documents/
├── dev-kit/       # this kit — never modify
└── mea_viewer/    # your plugin (from templates/starter/, id already set)
```

   Another plugin later, with the same kit:
   `.\dev-kit\new-plugin.ps1 -PluginId other_plugin` (macOS/Linux: `./dev-kit/new-plugin.sh other_plugin`).

2. **Work in the plugin folder** and call the kit scripts from there:

```powershell
cd mea_viewer                   # your plugin, next to dev-kit/
..\dev-kit\setup-dev.ps1        # tools/ + .python/ + .venv/ in mea_viewer/
..\dev-kit\smoke-worker.ps1     # optional: worker smoke test
```

macOS / Linux: `../dev-kit/setup-dev.sh`, `../dev-kit/smoke-worker.sh`, and later
`../dev-kit/prepare-publish.sh` (same behavior as the `.ps1` scripts).

3. Edit **`plugin.toml`** (`id` must match the folder name; set **`version`** for each publish; plus `name`, `description`, `entity_keys`, …).
4. Edit **`main.py`** (`run()` or `build_ui()`).
5. Add runtime libs to **`requirements.txt`** if needed (PySide6, numpy, …).
6. Publish and import into the database:

```powershell
..\dev-kit\prepare-publish.ps1   # → mea_viewer/publish/
# NeuroRehab → Plugins → Import plugin to database… → mea_viewer/publish/
# Then: To install on that version row + Apply changes (creates venv on the workstation).
```

Bump `version` in `plugin.toml` when you want a new catalog entry that can run
**side by side** with an older install (`id@version` on the workstation). Re-uploading
the same `id` + `version` replaces that package only.

Full reference: **[GUIDE.md](GUIDE.md)** · Security: **[SECURITY.md](SECURITY.md)** · Patterns: **[examples/](examples/)**

---

## What is in this folder (read only)

| Path | Role |
|------|------|
| `templates/starter/` | Starter plugin (`plugin.toml`, `main.py`, `requirements.txt`) copied next to the kit by `new-plugin` / **Download dev-kit…** |
| `examples/` | Ready-made patterns (copy into **your plugin folder**) |
| `neurorehab_plugin/` | SDK — dev only, **not** published |
| `GUIDE.md` | Complete developer reference |
| `new-plugin.ps1` / `.sh` | Create `../<plugin_id>/` from the starter |
| `setup-dev.ps1` / `.sh` | Plugin dev environment (created in the plugin folder) |
| `smoke-worker.ps1` / `.sh` | Verify the worker subprocess loads your entry |
| `prepare-publish.ps1` / `.sh` | Build `<plugin>/publish/` for **Import plugin to database…** |
| `kit-common.ps1` / `.sh` | Shared helpers of the scripts |
| `VERSION` | Kit sync date (maintainers: updated by `assemble-kit.ps1`) |
| `CHANGELOG.md` | Kit release notes vs NeuroRehab client |
| `sync-sdk.ps1` / `.sh` | Maintainers only, in the repository: refresh SDK from repo root |

## What is in your plugin folder

| Path | Role |
|------|------|
| `plugin.toml` | Your plugin manifest (start here) |
| `main.py` | Entry point — read-only button plugin from the starter |
| `requirements.txt` | Runtime deps → worker venv on each client |
| `requirements-dev.txt` | Optional: local-only dev tools (pytest, ruff, …) |
| `tools/`, `.python/`, `.uv-cache/`, `.venv/`, `.pycache/` | Generated by `setup-dev` — never commit |
| `publish/` | Generated by `prepare-publish` — never commit |

Nothing else is required to run the plugin locally or import it to the server.

---

## Choose a pattern

| Goal | Example folder |
|------|----------------|
| Button + read selected rows | Root `main.py` (default) |
| Standalone PyQt window (no selection) | [examples/standalone_gui/](examples/standalone_gui/) |
| Auto Information panel on row click | [examples/on_select_panel/](examples/on_select_panel/) |
| Buttons always visible (`build_ui`) | [examples/persistent_buttons/](examples/persistent_buttons/) |
| Custom Qt window in worker (reopen after close) | [examples/worker_window/](examples/worker_window/) |
| Limit to tables / sub-types | [examples/scope_targeting/](examples/scope_targeting/) |
| Read a referenced record (outgoing) | [examples/outgoing_references/](examples/outgoing_references/) |

Copy an example: duplicate its `plugin.toml` + `main.py` (and extra files) into
**your plugin folder** — never edit the example inside `dev-kit/`.

---

## Runtime (one sentence)

Plugins with `requirements.txt` run in an isolated **worker subprocess**
(`plugins/venvs/<plugin_id>/python.exe`, piped I/O). The NeuroRehab
GUI renders authorized zones and dialogues; plugin code never writes to the database.
Selection changes trigger a single batched UI refresh (no flicker). Heavy read loops
should use **`invoke_batch()`** (see [GUIDE.md — Performance](GUIDE.md#performance--many-api-calls)).

See [GUIDE.md — Architecture](GUIDE.md#architecture).

---

## Maintainers (repo root)

Refresh the embedded SDK and kit date:

```powershell
cd plugins
.\assemble-kit.ps1                    # sync SDK + bump VERSION in the shared kit
.\assemble-kit.ps1 -OutputDir "C:\Projects" -PluginId "my_plugin"   # C:\Projects\dev-kit + C:\Projects\my_plugin
# macOS / Linux:
./assemble-kit.sh
./assemble-kit.sh --output-dir ~/Projects --plugin-id my_plugin
```

Or, in the repository copy `plugins/dev-kit/` only: `.\sync-sdk.ps1`
(a downloaded `dev-kit/` is never modified).

Distribute the kit via the app:

1. Maintainer: `cd plugins ; .\assemble-kit.ps1` → `plugins/dist/neurorehab-dev-kit.zip`
2. Admin: **Plugins → Publish dev-kit to server…**
3. Developers: **Plugins → Download dev-kit…** + plugin id → `dev-kit/` and the plugin folder side by side
