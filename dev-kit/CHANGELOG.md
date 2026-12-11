# Dev kit — current compatibility

| Component | Version |
|-----------|---------|
| Kit stamp (`VERSION`) | **2026-12-11** |
| Client version (`CLIENT_VERSION`) | **1.3.0** |
| Server version (`SERVER_VERSION`) | **1.3.0** |
| Python (dev + client + plugin venvs) | **3.11.7** |
| `PLUGIN_API_VERSION` / `api_version` in `plugin.toml` | **1** |
| Package `version` in `plugin.toml` | **required on upload** (`MAJOR.MINOR.PATCH`) |
| PySide6 in client | 6.11.x |
| Default API port (NAS) | **32772** |
| Kit zip on NAS storage | `assets/dev-kit.zip` |

## 2026-12-11 — Version **1.3.0** (scripts fixes)

- `CLIENT_VERSION` **1.3.0** and `SERVER_VERSION` **1.3.0**
  (`min_server_version` **1.3.0**): redeploy the API before installing the
  client. `PLUGIN_API_VERSION` stays **1**; existing plugins keep working.
- `setup-dev.sh` now reads the Python override from **`NR_PYTHON_VERSION`**
  only. It used to read `PYTHON_VERSION`, which Python Docker images and CI
  runners already export, so it installed the wrong Python (e.g. 3.11.18)
  and setup failed. `setup-dev.ps1` is unchanged.
- `new-plugin.sh` is executable in the kit zip.
- `assemble-kit.sh` (macOS / Linux) builds the same layout as
  `assemble-kit.ps1`; it needs `rsync` and `zip`.

## 2026-12-10 — `on_form_changed`: live Add/Edit draft

- New optional hook **`on_form_changed(api, context, ui, *, changed_fields,
  draft, variant_id, form_mode)`**. The host calls it after each user edit in
  an open Add / Edit / Duplicate form (debounced, only when the draft really
  changed). It may return `suggested_values`, applied like `on_file_chosen`.
- See GUIDE (`on_form_changed`) and `examples/form_change_watch`.

## 2026-12-10 — Plugins target what users see: names, never internal keys

Users never see the internal keys of tables, subtypes, attributes and
links, so plugin targeting no longer reads them either. New elements get
opaque keys (`tbl_…`, `sub_…`, `att_…`, `lnk_…`) that are never built from
the name. Existing keys do not change.

- **`entity_keys`** (manifest name unchanged) lists **table names** as shown
  in the UI, case-insensitive. A table's internal key no longer matches.
  Renaming the table therefore stops the plugin from applying to it.
- **`variant_keys`** in `[[plugin.when]]` lists **subtype names**. The
  subtype key no longer matches.
- **`[[plugin.when.fields]]`** names the attribute with **`label = "..."`**
  (the label shown in the UI). `key` / `field` are still read, but as a
  label, never as a field key.
- **`field_key_for_label(..., variant=...)`** takes the subtype **name**. The
  fallback to the selection's subtype uses `primary_variant_label`.
- New **`entity_id_for_label(name)`**. `entity_id_for_key` is deprecated.
- Deprecated, kept for this `api_version` (do not compare them to names):
  `PluginContext.entity_key`, `PluginContext.primary_variant_key`,
  `PluginRecord.variant_key`, and the `entity_key` / `variant_key` fields of
  schema rows. They will be removed with a later `api_version`.
- Unchanged: `PluginRecord.data` is still keyed by field key, and
  `get_field`, `list_files`, `folder_tree`… still take a field key. Get it
  with `field_key_for_label` and treat it as an opaque handle.

## 2026-12-09 — Kit layout: `dev-kit/` is read only, plugins live next to it

- **Rule:** the `dev-kit/` folder must never be modified. Each plugin is
  developed in its own folder **next to** `dev-kit/` (same parent folder),
  named after the plugin id. The old flat layout ("this folder is the
  plugin") is gone.
- The starter `plugin.toml` / `main.py` / `requirements.txt` moved to
  `templates/starter/`. The kit root no longer has a `plugin.toml`, and
  `requirements-dev.txt` was removed (an optional one can live in the plugin
  folder).
- **Download dev-kit…** asks for the plugin id and creates `dev-kit/` plus
  the plugin folder beside it. An existing plugin folder is left unchanged;
  an existing `dev-kit/` is replaced.
- New `new-plugin.ps1` / `.sh` creates `../<plugin_id>/` from the starter.
- `setup-dev`, `smoke-worker` and `prepare-publish` act on the plugin folder
  (current folder, or `-Plugin <path>` / a folder argument). They refuse a
  plugin inside `dev-kit/` or anywhere other than next to it. They write only
  into the plugin folder: `tools/`, `.python/`, `.uv-cache/`, `.venv/`,
  `.pycache/` and `publish/`. The SDK is linked into `.venv` with a `.pth`
  file instead of an editable install.
- `assemble-kit -OutputDir <parent>` creates `<parent>/dev-kit/` +
  `<parent>/<PluginId>/`.
- Publish / download of the kit zip now require
  `templates/starter/plugin.toml`. Older kits are rejected: rebuild with
  `assemble-kit` and **Publish dev-kit to server…** again.
- The per-row **Download for editing** action of the Plugins tab was removed.

## 2026-12-08 — Kit (SDK fix: `watched_records`)

- `PluginContext.watched_records` raised `TypeError` (duplicated
  `@property`). It now returns `selected_records` when `row_scope =
  "selection"` and `table_records` when `row_scope = "table"`.
- Multi-row selection is unchanged: every selected row is in
  `context.selected_records`, field values in `record.data`. Use
  `selection_mode = "multiple"` (2+ rows) or `"one_or_more"` (1+ rows).
- `CLIENT_VERSION` **1.2.4**, `SERVER_VERSION` **1.2.1** (no server
  change). `PLUGIN_API_VERSION` stays **1**.

## 2026-11-24 — Version **1.2.4** (table opens before plugins)

- `CLIENT_VERSION` **1.2.4**; `SERVER_VERSION` stays **1.2.1** (no server
  change, no redeploy; `min_server_version` **1.2.1**).
- Opening a table that has plugins no longer waits for those plugins.
  The tab is shown first, like a table with no plugins. Workers start on
  a background thread (same idea as loading the table rows). Buttons are
  painted on the interface thread once the workers are ready.
- A row click during that startup does not start a worker on the interface
  thread. The buttons follow the selection that is current when they appear.
- SDK unchanged (`PLUGIN_API_VERSION` **1**). One read-only token per
  signed-in user, still not one token per button.

## 2026-11-24 — Version **1.2.3** (plugin buttons in the background)

- `CLIENT_VERSION` **1.2.3**; `SERVER_VERSION` stays **1.2.1** (no server
  change, no redeploy; `min_server_version` **1.2.1**).
- Plugin buttons are decided off the interface thread. `row_scope =
  "selection"` (default) watches the selected rows; `row_scope = "table"`
  watches the rows loaded for the current table. If none match, nothing
  is drawn.
- One read-only token per signed-in user, minted at login or plugin
  install and reused. Button display does not request another token.
  The worker keeps its HTTP connection until that token changes.
- A button row is rebuilt only when its button count changes or a button
  wraps. Otherwise the buttons stay and the click action is updated.
  The shared button stylesheet is set once on the zone container.

## 2026-11-23 — Version **1.2.2** (macOS plugin development and packaged Mac app)

- `CLIENT_VERSION` **1.2.2**; `SERVER_VERSION` stays **1.2.1** (no server
  change, no redeploy; `min_server_version` **1.2.1**).
- **Dev-kit on macOS / Linux**:
  - `prepare-publish.sh` reads `entry` / `selection_mode` with POSIX
    classes (`[[:space:]]`); BSD `sed` on macOS used to read the whole line
    as the entry.
  - `setup-dev.sh` unpacks uv with `--strip-components=1` and checks that
    the binary exists.
  - All `.sh` scripts are stored executable (git mode `100755`);
    `.gitattributes` forces LF line endings for `*.sh`, so a Windows
    checkout no longer produces CRLF scripts that bash cannot run.
  - **Download dev-kit…** restores Unix file modes from the zip; `.sh`
    files are made executable even when the zip was made on Windows.
  - Maintainers: new `plugins/assemble-kit.sh` (bash port of
    `assemble-kit.ps1`: `--output-dir`, `--plugin-id`, `--zip-path`,
    `--force`; the zip keeps Unix modes).
  - README / DEVELOPMENT docs list the macOS commands.
- **Packaged Mac app** (plugin workers):
  - `host_python` is a relocatable copy of the uv-managed Python, never a
    venv (a venv pointed at the build Mac and failed elsewhere). The
    `.app` bundle gets its own `host_python`; the build checks both.
  - Workers whose venv has its own PySide6 no longer inherit the app's
    `QT_PLUGIN_PATH` / `QML2_IMPORT_PATH` or its `Frameworks` folder in
    `DYLD_LIBRARY_PATH`. Fixes *Could not load the Qt platform plugin
    "cocoa"* (two Qt copies in one process).
  - The app no longer puts its own `Frameworks` (SDK, PySide6) on the
    worker's `PYTHONPATH`; the SDK is synced into the plugin venv instead.
    Fixes workers that died on start (`libshiboken`), so plugin buttons
    never appeared.
  - Plugin venv interpreters are no longer resolved through the
    `bin/python` symlink to the base Python (`NR_PLUGIN_PYTHON`, SDK sync
    target), which lacked the plugin's packages.
- **Plugin authors — action needed on macOS**: a plugin that shows dialogs
  (`show_message`, `show_info`, `show_table`, `open_window`, `run_task`
  busy window) must list `PySide6==6.11.1` in `requirements.txt`. The Mac
  app does not lend its Qt to workers; without PySide6 those calls are
  skipped without a message. Build file paths with `pathlib` / `os.path.join`,
  never a hard-coded `"\\"`: on macOS a backslash is part of the file name.
- **Security**: unchanged — plugins stay read-only (`PLUGIN_READONLY_OPS`
  still **25** ops), `PLUGIN_API_VERSION` stays **1**. Workers are more
  isolated than before (no app packages on their import path).
- Kit stamp refreshed; SDK unchanged.

## 2026-11-20 — Version **1.2.1** (Manage subtypes / actions responsiveness)

- `CLIENT_VERSION` **1.2.1** and `SERVER_VERSION` **1.2.1**. Additive
  migration `idx_audit_log_table_record` plus a faster subtype-history
  query — redeploy the server before publishing the client
  (`min_server_version` **1.2.1**).
- Desktop only: Manage subtypes opens immediately (schema-manage bundle
  loads on a dedicated connection); history is debounced and loaded off
  the UI thread; Manage actions history is async; saving automatic
  actions adopts the local schema-touch so the poller does not rebuild
  every table tab; filterable combo and help-tip overlays ignore deferred
  callbacks after the widget is deleted.
- **Purge**: unchanged from 1.2.0 (Schema trash restore window, preview
  counts for automatic actions and journal, four rule hosts).
- **Security**: unchanged — plugins stay read-only (`PLUGIN_READONLY_OPS`
  still **25** ops; automation save/history/purge still blocked). User
  rights (`can_run_purge`, `can_change_retention`, schema/actions flags)
  unchanged. `PLUGIN_API_VERSION` stays **1**.
- Kit stamp refreshed; SDK re-synced (no SDK API change).

## 2026-11-20 — Version **1.2.0** (table actions, tab hiding, purge, publish)

- `CLIENT_VERSION` **1.2.0** and `SERVER_VERSION` **1.2.0** (new invoke ops,
  new `/preferences/hidden-shell-tabs` and `/preferences/shell-tabs/{tab_key}`
  routes, table `user_shell_tab_preference` created on first use). `min_server_version` is **1.2.0**: redeploy
  the server image before publishing the client. The API now refuses to
  publish a client that needs a newer server than itself.
- **Table-level automatic actions** (Tables tab → **Manage actions…**). They
  run for every subtype and live on shared reference attributes
  (`entity_field.config`) or, without a reference, on the table itself
  (`entity_def.config["automation_rules"]`, host key `__table__`). A table
  rule without a reference can also update the current row. Subtype rules
  are unchanged and cannot overwrite table rules.
- Plugins: still **read-only**. The SDK blocks the new ops
  (`save_entity_automation_rules`, `list_entity_automation_rule_history`,
  `list_entity_automation_rule_item_history`,
  `preview_entity_automation_rule_change_kinds`) and the server whitelist
  does not list them. `get_entity_def` / `list_entity_defs` may now return
  `config["automation_rules"]`; treat it as opaque host data.
  `PLUGIN_API_VERSION` stays **1**; whitelist stays **25** read ops.
- Rights: table-rule history needs **Create / edit tables** or **Create /
  edit subtypes** (subtype-rule history still needs the subtype right).
  Saving table rules needs the action right matching each change
  (create / edit / delete-restore), plus view access to that table.
- **Purge**: one scan covers the four places rules are stored (subtype and
  table reference attributes, subtypes, tables). The Home purge preview now
  counts automatic actions (it always showed 0 before) and journal entries.
  Tables, subtypes, attributes, and automatic actions stay restorable for
  the **Schema trash** window (they were checked against the Records
  window while the purge used Schema trash). The server also refuses to
  restore a rule past that window.
- Home → **Tabs** hides Tree / Plugins / Team / Inventory per account
  (Plugins still needs plugin rights). New date picker in forms.
- Build: `build-windows.ps1 -Zip` / `build-macos.sh --zip` write and check
  the publish zip. `scripts/publish_client_release.py` checks the zip and the
  server version before uploading (`--dry-run` stops there). Home →
  **Publish client…** does the same checks and pre-fills notes from the zip.
- Kit stamp refreshed; SDK re-synced.

## 2026-11-17 — Version **1.1.2** (reference conversion, Related rows refresh)

- `CLIENT_VERSION` **1.1.2** and `SERVER_VERSION` **1.1.2**. The reference
  conversion below runs on the desktop host and in `/plugin/invoke` results,
  so redeploy the server image before publishing the client
  (`min_server_version` **1.1.2**).
- Reference values in `record.data`: the record's own subtype is read first,
  then the other subtypes as a fallback (keys left by a previous subtype are
  still converted). Each key is converted once, so a key shared by several
  subtypes (for example `mapping` on three MEA subtypes) no longer returns a
  wrong local id.
- Purge: a single reference whose target row was permanently deleted is
  `None` for plugins instead of the raw global id (purge only scrubs keys of
  the record's current subtype). Purged ids were already dropped from
  multi-reference lists.
- Related rows stay on screen during background refreshes and repaint only
  when the rows changed.
- SDK unchanged (`PLUGIN_API_VERSION` **1**). Kit stamp refreshed.

## 2026-11-17 — Version **1.1.1** (cleanup, journal purge)

- `CLIENT_VERSION` **1.1.1** and `SERVER_VERSION` **1.1.1** (both bumped:
  plugin file streaming / `find_record_files` is now the stamped server
  contract, and retention purge deletes automatic-action journal rows whose
  source row is gone). `min_server_version` is **1.1.1**. Redeploy the
  server image before publishing the client.
- Retention **purge** removes `automation_execution_log` rows after the
  source row is hard-deleted (daily purge, Home purge, and Empty trash for
  that table). Preview and Home/audit `PURGE` details include
  `automation_journal`. Journal rows for rows that still exist stay.
  Audit log and revision snapshots stay permanent. Catalogue plugins are
  still not removed by purge.
- Related rows use `entity_record_reference` (filled from the JSON on
  write). Purge drops outgoing index rows with the source record, rebuilds
  them when dangling references are scrubbed, and deletes index rows for a
  reference attribute when that attribute or its subtype is hard-purged.
  The index is not a separate Home counter.
- Dead helpers removed: unused plugin download-cache reuse
  (`cached_plugin_download`, `plugin_download_target`, `save_bytes_to_temp`),
  unused UI/policy/schema helpers (`get_ui_theme`, `tab_page_help_bar`,
  `run_with_upload_feedback`, `plugin_needs_venv`, `record_id_sort_labels`,
  `require_any_permission`, `validate_pg_identifier`,
  `configured_default_value`, `read_local_install_manifest`,
  `rich_text_data_needs_image_persist`, download-by-type menu builder and
  the unused file/folder field probe), and host copies of worker-local
  plugin dialogs (`show_message`, `open_window`, `run_task`, CSV export).
  Each `open_file` / `save_file_to_temp` still downloads a new local file.
  The plugin SDK surface is unchanged (`PLUGIN_API_VERSION` **1**).
- Docs, build notes, and `scripts/publish_client_release.py` aligned on
  **1.1.1**. Kit stamp refreshed; SDK re-synced.

## 2026-11-16 — Plugin file access (same speed as manual open)

- `open_file` / `save_file_to_temp` stream the file to disk in 4 MiB chunks
  on a dedicated connection, with `Range` resume. They no longer load the
  whole body into memory. `download_file` / `download_bytes` stay the
  in-memory path for plugins that parse content.
- Each `open_file` / `save_file_to_temp` downloads a new local file.
  A previous copy of the same storage key is not reused.
- While a plugin streams a file, the activity card shows byte progress.
- `find_files(record_id, name=…, file_id=…, field_keys=…)` looks up files
  on one record in a single invoke (`find_record_files`). Server whitelist
  is **25** read ops. `PLUGIN_API_VERSION` stays **1**.
- `folder_tree` and the multi-field / multi-record list helpers send one
  batched request instead of one call per field.
- A manual plugin **Run** reuses the plugin session token while the
  selection is unchanged.
- `CLIENT_VERSION` / `SERVER_VERSION` stay **1.1.0**. Kit stamp refreshed;
  SDK re-synced.

## 2026-11-11 — Version **1.1.0** (rich text images, schema UX)

- `CLIENT_VERSION` **1.1.0** and `SERVER_VERSION` **1.1.0** (both bumped:
  rich-text images on NAS / download policy, schema defaults & uniqueness,
  Combo fields, type migration, column filters, Manage-actions / form UX).
  `min_server_version` is **1.1.0**. Redeploy the server image before
  publishing the client.
- Rich text: pasted/inserted images upload as `entity_record_file` rows with
  `file_kind=rich_image`; HTML stores `neurorehab-file:{logical_key}` (no
  base64 in JSONB). Viewers of the row can load those images without
  `can_download_files`. File attributes show inline image thumbnails when
  download is allowed.
- Schema / data entry: optional **default values**, **uniqueness rules**,
  **Combo** attributes, broader type migration (lists ↔ text/number, team
  member → multi), per-column list filters, Related-label checkboxes,
  Manage actions on every subtype, plugin **form file suggest** draft hook
  (`examples/form_file_assist`), and non-modal Add/Edit windows.
- Inventory: list stays on catalog columns (Table / Row ID / Subtype /
  Label); filter by table via the **Table** column header (the separate
  Table combo is removed). A search match adds a column; a **black** cell
  means that row does not have the attribute. Manage subtypes button rows
  use transparent hosts so they keep the zone background.
- Plugin SDK whitelist is **24** read ops (`get_record_file_by_path` added
  for rich-image / path lookup). `PLUGIN_API_VERSION` stays **1**.
- Retention **purge** updated for rich-text images and **three Home
  windows**: Records (rows + folder/file trash including `rich_image`),
  File versions, Schema trash (tables / subtypes / attributes / actions).
  Orphan NAS cleanup also keeps keys still cited by `neurorehab-file:` in
  live or revision rich-text HTML. Audit `PURGE` details list all three
  windows. Audit log stays permanent; catalogue plugins are still not
  removed by purge. Unit + file-storage orphan tests re-verified.
- Docs aligned (`Features_Guide`, `ARCHITECTURE`, `deploy/README`,
  `build/README`, READMEs, GUIDE). Build hidden imports cover rich text /
  defaults / uniqueness / column filters / file preview.
- Kit stamp refreshed; SDK re-synced; Windows client rebuild ships
  `client_manifest.json` **1.1.0** (`min_server_version` **1.1.0**).

## 2026-10-23 — Version **1.0.7** (Inventory search, folder tree)

- `CLIENT_VERSION` **1.0.7** and `SERVER_VERSION` **1.0.7** (both bumped:
  Inventory `search_text` / `attributes`, and related-row scans no longer
  read a choice list as a record id). `min_server_version` is **1.0.7**.
  Redeploy the server image before publishing the client.
- Inventory search covers every attribute of rows the account may view,
  including hidden columns and subtype attributes not on screen. Each
  match becomes a column; a struck-through cell means the row does not
  have that attribute. **Open in table** replaces Edit, Duplicate, and
  Actions preview. Information uses the same form as the row's own table:
  shared attributes plus that subtype only, including files and folders.
- Plugin SDK: `folder_tree` returns the folder-attribute tree the record
  panel shows (read-only; built from `list_folders` + `list_files`). A
  file dict from that tree is input for `open_file` / `save_file_to_temp`
  / `download_file`. Duplicate display names stay in the tree; use the
  file `id`. `field_key_for_label` raises `ValueError` when several
  attributes share a label unless `variant=` is passed. Server whitelist
  stays **22** read ops.
- Docs aligned (`Features_Guide`, help tip, tutorials, `GUIDE.md`,
  `DEVELOPMENT.md`, READMEs, `build/README`).
- Retention **purge unchanged** (audit log stays permanent; catalogue
  plugins are still not removed by purge). Unit + scheduler purge tests
  re-verified.
- Kit stamp refreshed; SDK re-synced; Windows client rebuild ships
  `client_manifest.json` **1.0.7** (`min_server_version` **1.0.7**).

## 2026-10-13 — Version **1.0.6** (Inventory selection)

- `CLIENT_VERSION` **1.0.6**. `SERVER_VERSION` stays **1.0.5** (no API change;
  no server rebuild). `min_server_version` stays **1.0.5**.
- Inventory: clicking a row highlights it immediately. Field values, history,
  and related rows load in the background, the same way as a table tab.
- Docs aligned (`Features_Guide`, help tip, tutorials, READMEs, `build/README`).
- Kit stamp unchanged (**2026-10-13**); SDK re-synced. Windows client rebuild
  ships `client_manifest.json` **1.0.6** (`min_server_version` **1.0.5**).

## 2026-10-13 — Version **1.0.5** refresh (access scope)

- Still **client 1.0.5 / server 1.0.5** (no version bump).
- Storage keys whose record row is gone are no longer treated as a global id
  (no cross-table file read or write).
- Entity-tab bundles omit labels and links for tables the account cannot view.
- Selection-scoped plugins no longer receive out-of-scope file names, folder
  counts, reference labels, or the full table row count. Reference formatting
  stays on the declared target table. `stored_file_exists` and storage byte
  totals reject keys that are not record paths.
- Retention **purge unchanged** (orphans are still removed by storage-path
  reference, not by record id; audit log stays permanent; catalogue plugins
  are still not removed by purge). Unit + scheduler purge tests re-verified.
- Kit stamp refreshed; SDK re-synced; Windows client rebuild ships
  `client_manifest.json` **1.0.5** (`min_server_version` **1.0.5**).

## 2026-10-13 — Version **1.0.5** (plugins off Inventory)

- `CLIENT_VERSION` **1.0.5** and `SERVER_VERSION` **1.0.5** (both bumped in
  lockstep for this release).
- Desktop: plugins never attach to the **Inventory** tab (toolbar, Information,
  related rows, plugin panel), even when `entity_keys` is omitted or the
  plugin names Inventory. Table tabs and Home are unchanged.
- Docs aligned (`Features_Guide`, help tip, tutorials, `GUIDE.md`,
  `DEVELOPMENT.md`, READMEs, `build/README`).
- Retention **purge unchanged** (audit log stays permanent; catalogue plugins
  are still not removed by purge). Unit + scheduler purge tests re-verified.
- Kit stamp refreshed; SDK re-synced; Windows client rebuild ships
  `client_manifest.json` **1.0.5** (`min_server_version` **1.0.5**).

## 2026-10-10 — Version **1.0.4** refresh (File/Folder rename)

- Still **client 1.0.4 / server 1.0.4** (no version bump).
- Desktop: **Rename…** for Folder-field files/folders/subfolders, and for
  File-field display names (edit form; applied on Update).
- Server invoke: `rename_record_folder` / `rename_record_file_by_id` (edit ACL);
  **not** in `PLUGIN_READONLY_OPS` (still **22** read ops).
- Plugin SDK: blocks `rename_*` write prefix (defense in depth). GUIDE /
  SECURITY / DEVELOPMENT / plugins README updated.
- Docs: `Features_Guide`, `build/README`; kit stamp refreshed; SDK re-synced.
- Windows client rebuild ships `client_manifest.json` **1.0.4**
  (`min_server_version` **1.0.4**).

## 2026-10-10 — Version **1.0.4** (client + server aligned)

- `CLIENT_VERSION` **1.0.4** and `SERVER_VERSION` **1.0.4** (both bumped in
  lockstep for this release).
- Deep verification: fixed subtype-combo / record-info test fakes after UI
  refresh paths (`get_entity_def`, `tab.entity`); PostgreSQL integration
  fixtures skip cleanly when the local Docker DB is down; added unit coverage
  that the Reference target combo lists the **current table** first.
- Follow-up from pre-release audit: Reference target combo again includes
  **Team** (avoids rewriting legacy team-refs on edit); schema Tree draws
  self-reference loops; Features Guide wording clarified; Word lock file
  `docs/~$atures_Guide.md` removed.
- Docs aligned (`Features_Guide`, root / ARCHITECTURE / build / plugins
  READMEs); kit stamp refreshed; SDK re-synced.
- Windows client rebuild ships `client_manifest.json` **1.0.4**
  (`min_server_version` **1.0.4**).

## 2026-10-09 — Version **1.0.4** (self-referencing Reference)

- `CLIENT_VERSION` **1.0.4** (`SERVER_VERSION` was still **1.0.0** that day).
- Reference / Multi-reference target combo includes the **current table**
  (listed first) so a row can link to another row of the same table; subtype
  scope and display fields apply to that table's subtypes as usual.
- Docs aligned (`Features_Guide`, root / ARCHITECTURE / build / plugins
  READMEs); subtype/attribute slides regenerated.
- Retention **purge unchanged** (still scrubs dangling reference / multi-
  reference ids via `scrub_references_to_targets`, including self-references).
  Unit + scheduler purge tests re-verified.
- Kit stamp refreshed; SDK re-synced; Windows client rebuild ships
  `client_manifest.json` **1.0.4** (`min_server_version` **1.0.0**).

## 2026-10-09 — Version **1.0.3** (subtype Key column)

- `CLIENT_VERSION` **1.0.3** (`SERVER_VERSION` stays **1.0.0**).
- **Manage subtypes…** and Tables → Sub-types list **Key** (`variant_key`)
  instead of the internal numeric id; Name unchanged. Uniqueness stays
  per table (`UNIQUE(entity_id, variant_key)`).
- Docs aligned (`Features_Guide`, root / ARCHITECTURE / build / plugins
  READMEs); subtype slides regenerated.
- Retention **purge unchanged** (soft-deleted subtypes, `variant_id` clear on
  remaining active rows). Unit + scheduler purge tests re-verified.
- Kit stamp refreshed; SDK re-synced; Windows client rebuild ships
  `client_manifest.json` **1.0.3** (`min_server_version` **1.0.0**).

## 2026-10-05 — Version **1.0.2** refresh (kit + build + zip)

- `SERVER_VERSION` corrected back to **1.0.0** (was mistakenly bumped to 1.0.2).
- Docs aligned (root / ARCHITECTURE / Features Guide / plugins READMEs).
- Kit stamp refreshed; SDK re-synced; Windows client rebuild ships
  `client_manifest.json` **1.0.2** (`min_server_version` **1.0.0**).

## 2026-10-05 — Version **1.0.2** (spreadsheet + scalar migration)

- `CLIENT_VERSION` **1.0.2** (`SERVER_VERSION` stays **1.0.0**).
- Desktop **Export…**: Excel/CSV of all table + subtype attributes; visible or
  selected rows; optional File/Folder attachments into `<file>_files` next to
  the spreadsheet (relative paths in cells).
- Desktop **Import…** on an existing subtype (max **10** rows/run); dry-run of
  values + File/Folder paths before any create; choice values must already
  exist (no list extension).
- Import when **creating a table** (table + subtype + attributes from columns)
  and when **creating a subtype**; File/Folder local paths supported on all
  spreadsheet imports (absolute or relative to the spreadsheet folder).
- Scalar attribute **type migration** (Text / Number / Date / Time / Boolean):
  preview → convert when compatible, else refuse with incompatibilities.
  Invoke ops: `preview_entity_field_migration` /
  `preview_variant_field_migration`.
- Docs aligned (`Features_Guide`, root / build / ARCHITECTURE / plugins READMEs).
- Full suite: **709** passed, **1** skipped (no failures).
- Kit stamp refreshed; SDK re-synced; Windows client rebuild ships
  `client_manifest.json` **1.0.2**.

## 2026-10-05 — Deep verification / test hardening (still **1.0.0**)

- Full suite: **703** passed, **6** skipped (no failures).
- Fixed automation unit fake for runtime journal
  (`_log_automation_execution` on `_FakeAutomationDB`).
- Fixed `test_pg_errors` so the temporary `psycopg` stub no longer leaks into
  later PostgreSQL integration tests.
- Re-verified Reference display fields from Specific subtypes (unit + picker /
  schema wiring) and retention purge integration against live PostgreSQL.
- Docs: Synology README aligned with additive `core/db/migrations.py`; Features
  Guide stamp; plugins README points at kit examples (removed dead MEA path).
- Kit stamp refreshed; SDK re-synced; Windows client rebuild ships
  `client_manifest.json` **1.0.0**.
- `build-windows.ps1` treats `uv` stderr progress as non-fatal (exit code wins).
- macOS build parity: `build-macos.sh` verifies onedir **and** `.app`, restores
  execute bits, keeps manifests/host_python in sync; `prepare-host-python.sh`
  probes `uv pip` like Windows; `client.spec` sets `CFBundleVersion` /
  `LSMinimumSystemVersion`. Run `./build/build-macos.sh` **on a Mac** to ship
  the `.app` (no cross-compile from Windows).

## 2026-10-02 — Reference display fields from specific subtypes (still **1.0.0**)

- Reference / Multi-reference **Display fields** may include attributes of the
  selected **Specific subtypes** (not only shared table attributes + Subtype
  pseudo-key `__variant__`). Entire-table scope stays table-only.
- UI: `ReferenceDisplayFieldsPicker` reloads when the subtypes picker changes;
  schema dialogs (table + subtype attributes) wired via `selectionChanged`.
- Backend: `_validate_reference_field_config` and `record_display_label` accept
  / resolve subtype attribute keys when `target_variant_ids` is set (same rule
  as cross-table automations).
- Docs: `Features_Guide.md` (Links + Automatic actions), `ARCHITECTURE.md`
  (reference config + automations), admin slides / tutorials regenerated.
- Retention **purge unchanged** (still scrubs dangling reference record ids
  only; orphaned display keys are ignored at render / rejected on next edit).
  Unit + scheduler purge tests re-verified.
- Versions unchanged: `CLIENT_VERSION` **1.0.0**, `SERVER_VERSION` **1.0.0**.
- Kit stamp refreshed; Windows client rebuild ships `client_manifest.json`
  **1.0.0**.

## 2026-10-01k — Keep-alive / remote-poll fix (still **1.0.0**)

- Desktop HTTP transport retries once on a fresh connection after a dropped
  keep-alive (`RemoteDisconnected` and similar), so the **Connection lost —
  retrying…** banner no longer flashes on every other 8 s remote-change poll.
- API uvicorn `timeout_keep_alive` raised to **75 s** (was default 5 s).
- Docs: `ARCHITECTURE.md`, `Features_Guide.md`, `build/README.md`, `client/README.md`.
- Versions unchanged: `CLIENT_VERSION` **1.0.0**, `SERVER_VERSION` **1.0.0**.
- Windows client rebuild ships `client_manifest.json` **1.0.0**.

## 2026-10-01j — Version **1.0.0** (stable)

- **First stable release:** `CLIENT_VERSION` **1.0.0**, `SERVER_VERSION` **1.0.0**.
- Deep re-verification: plugins remain **read-only** end-to-end
  (`PLUGIN_READONLY_OPS` = **22** ops, no write-like names; SDK prefix blocks;
  HTTP `/api/v1/plugin/*` only; JWT scope authoritative; soft-deleted rows
  denied; host IPC buttons-only; worker subprocess isolation). Audit: **0**
  write-like client ops leaked into the plugin whitelist; purge / trash /
  CRUD ops all rejected for plugins.
- Retention purge re-verified (unit + integration): daily scheduler + Home
  manual, advisory lock, preview, hard-delete of expired soft-deleted data,
  audit `PURGE` event, audit log never purged.
- Docs aligned (`Features_Guide`, `build/README`, kit README); kit SDK
  re-synced; Windows client rebuild ships `client_manifest.json` **1.0.0**.

## 2026-10-01i — Security verification / readiness / kit+build

- Deep security pass: plugins remain **read-only** end-to-end (SDK prefix
  blocks, HTTP `/api/v1/plugin/*` only, server `PLUGIN_READONLY_OPS` whitelist
  of **22** ops with no write-like names, JWT `allowed_record_ids` authoritative,
  host IPC allowlist buttons-only, worker subprocess isolation).
- `/health/ready`: optional purge/storage enrichment must not flip readiness to
  503 after a successful `SELECT 1` (tuple/dict row safe).
- Sync isolation test updated for `_sync_enabled_plugin(..., progress=…)`.
- `CLIENT_VERSION` **0.9.29**, `SERVER_VERSION` **0.9.16**.
- Kit SDK re-synced; **217** plugin unit tests + **32** HTTP security tests green.

## 2026-10-01h — Reliability / diagnostics / retention cascade

- `CLIENT_VERSION` **0.9.28**, `SERVER_VERSION` **0.9.15**.
- Table soft-delete **cascades** active rows (shared `deleted_at`); restore
  restores those cascaded rows (pre-trashed rows stay trashed).
- Plugin worker stderr → `.plugin_worker.log`; script launch log rotation;
  venv failures → `.venv_install.log`.
- Client update: plugins moved **after** atomic rename; lock-enum failure
  refuses update; helper must stay alive before quit.
- Offline banner + entity Retry; startup preference sync surfaced; plugin
  quarantine/venv banners + Clear error & retry.
- Audit list capped (500/2000); plugin zip stream-to-disk; upload/zip limits;
  pool health-check + shutdown `close_pool`; invoke errors sanitized; plugin
  catalog gated by `can_use_plugins`; first-admin advisory lock; JWT default
  **120** min.
- Explicitly **not** changed (user request): client `/invoke/batch` limit,
  HTTPS login force, lockout TTL.
- Kit SDK re-synced; **666** unit tests green.

## 2026-10-01b — Docs timeout drift / prepare-publish packages

- GUIDE: `build_ui` host timing corrected — worker configure/ready ~**45 s**,
  run/`build_ui` waits are unlimited (Stop), not a 15 s hard kill.
- `prepare-publish`: also copies root Python packages (`*/__init__.py`),
  still excluding `.venv`, `__pycache__`, `examples`, SDK, etc.
- SECURITY: note that `os.system` / `asyncio` subprocesses are outside the
  stdin `DEVNULL` guard.

## 2026-10-01 — Verification pass (docs / kit / build)

- Full regression: **661** unit tests green (quarantine test updated for
  `id@version` instance keys used by `set_machine_enabled`).
- Packaged `client.log` confirmed next to the executable (`frozen=True`).
- Docs aligned to **0.9.27** / **0.9.14**: `build/README.md`, Features Guide,
  client / plugins README paths (`cache/<id>@<version>/`).
- Kit stamp refreshed; SDK re-synced from `neurorehab_plugin/`; Windows client
  rebuild ships `client_manifest.json` **0.9.27**.

## 2026-09-11g — Worker subprocess stdin guard

- `CLIENT_VERSION` **0.9.27** (`SERVER_VERSION` stays **0.9.14**).
- Plugin worker installs a `subprocess.Popen` guard so omitted / `None` stdin
  becomes `DEVNULL`. Children no longer inherit the host IPC stdin pipe (that
  hang looked like a multi-minute “slow” analysis while the same CLI finished
  quickly outside the worker).
- Public helpers: `plugin_popen` / `plugin_run` from `neurorehab_plugin`.
- GUIDE / SECURITY updated; kit SDK re-synced from `neurorehab_plugin/`.

## 2026-09-11f — Plugin package versioning

- Plugins declare a package **`version`** in `plugin.toml` (semver-like
  `MAJOR.MINOR.PATCH`). Upload requires it; local omit defaults to `1.0.0`.
- Catalog identity is `(id, version)`: re-upload replaces that version only;
  a new version is a separate installable row.
- Workstations install side by side under `id@version` (cache, venv, workers,
  favorites, host button labels `Name (vX.Y.Z)`).
- GUIDE / README / starter `plugin.toml` / examples updated; kit SDK re-synced
  from `neurorehab_plugin/`.

## 2026-09-11e — Concurrent plugin launches

- `CLIENT_VERSION` **0.9.26** (`SERVER_VERSION` stays **0.9.14**).
- Host accepts other plugins' `run` / button clicks while a plugin UI session
  is already open (deferred out of `processEvents`, then started). Same-plugin
  clicks are queued on that worker. Nested `build_ui` refresh is still skipped.
- Win32 foreground lock is depth-counted so concurrent sessions do not unlock
  each other early; window handoff retries while another session is active.

## 2026-09-11d — Host must stay responsive during plugins

- `CLIENT_VERSION` **0.9.25** (`SERVER_VERSION` stays **0.9.14**).
- Host IPC wait pumps **user input** so NeuroRehab stays clickable while a
  plugin worker runs; `build_ui` also pumps (still without Win32 foreground
  lock). (Historical note: a **15 s** `build_ui` hard timeout was documented
  here; current host uses ~**45 s** configure/ready and unlimited
  run/`build_ui` waits — see 2026-10-01b.)
- GUIDE: new **Host responsiveness (MUST)** section; SECURITY / README /
  `PluginUi` docs updated. Kit SDK re-synced from `neurorehab_plugin/`.

## 2026-09-11c — Code cleanup / shared modules

- `CLIENT_VERSION` **0.9.24** (`SERVER_VERSION` stays **0.9.14**).
- Shared automation value codec: `core/services/automation_rule_values.py`
  (desktop editor + history formatting).
- Unified `IntegrityError` / `PgGrantWarning` (client re-exports core),
  `APP_DISPLAY_NAME`, and `INVOKE_BATCH_LIMIT` (50) for client + plugin batch.
- Desktop: `form_layout.py`, `spreadsheet_column_map.py`, `field_actions/` package;
  `RemoteDatabase` cache mutation sets at module level; dead folder kwargs removed.
- Audit/UI labels: ASCII `quote_label()` instead of French guillemets in
  `meta_repository` / `meta_automations`.

## 2026-09-11b — Homogenize docs / purge UI / kit / build

- `CLIENT_VERSION` **0.9.23** (`SERVER_VERSION` stays **0.9.14**).
- Retention purge: shared `format_purge_home_summary` so Home dialog counts
  match audit `PURGE` details (same stats keys).
- Docs/config English homogenization: root `.env.example`,
  `build/requirements-build.txt`; `server/README.md` + `ARCHITECTURE.md`
  list `preferences` router; Features Guide stamped for 0.9.23.
- MEA sample `plugin.toml` English-only (name/description/comments).
- Kit stamp refreshed via `assemble-kit.ps1`; SDK re-synced from
  `neurorehab_plugin/`.

## 2026-09-11 — Cleanup pass (docs / kit / purge / build)

- `CLIENT_VERSION` **0.9.22** (`SERVER_VERSION` stays **0.9.14**).
- Removed obsolete shims (`server/deps.py`, `server/routers/invoke_common.py`),
  legacy tutorial generators/copies, unused slide assets, and dead client/core
  helpers / compat aliases.
- `client/domain/constants_meta.py` is now a re-export of
  `core.models.constants_meta` (same pattern as `models.py`).
- Docs aligned: `ARCHITECTURE.md` / `README.md` / `server`+`client` READMEs /
  purge wording (SQL tables vs stats keys) / Synology `TZ` comment /
  admin tutorial purge slides.
- Kit stamp refreshed via `assemble-kit.ps1`; SDK re-synced from
  `neurorehab_plugin/`.

## 2026-09-10c — Plugin local ids + Home table access

- Plugins only see **table-local** record ids (`#N` / `local_id`), never the
  global primary key. Reference field values in `data` are local ids too.
- `PluginApi` methods that take a record id accept an optional `entity_id`
  (defaults to the active table) so the server can resolve local → global.
- Home plugins: declare readable tables with `entity_keys` in `plugin.toml`.
  Access is the intersection of that declaration and the user's live view
  rights (`allowed_entity_ids` in the plugin JWT). Omit `entity_keys` for
  UI-only Home buttons (no row data).
- GUIDE / DEVELOPMENT / `examples/home_buttons` updated; kit SDK re-synced.

## 2026-09-10b — Selection UI performance (`selection_ui`)

- SDK `manifest.py`: `selection_ui` (`none` / `enable` / `rebuild`) plus
  helpers `selection_ui_mode` / `selection_affects_ui` /
  `selection_needs_worker_rebuild`. Legacy `ui_depends_on_selection` still
  maps to `none` / `rebuild`.
- Host (client): cheap launcher / enable-only sync on row select; heavy
  `build_ui` / `on_select` worker work is debounced and run cooperatively
  (one plugin per event-loop turn).
- GUIDE: document `selection_ui`, update “Host refresh on selection”.
- Starter `plugin.toml` comments for `selection_ui`.
- Kit SDK re-synced from repo `neurorehab_plugin/`.

## 2026-09-10 — Client 0.9.21 (Mac hardening + CSV import)

- `CLIENT_VERSION` **0.9.21** (`SERVER_VERSION` stays **0.9.14**).
- macOS packaged updates: restore execute bits after zip extract, unwrap
  `.app` → `Contents/MacOS`, relaunch via `open -n`, lock probe via `ps`
  (no `/proc`).
- CSV subtype import: auto-detect encodings (UTF-8 / Windows-1252 /
  MacRoman / …); trim trailing empty header columns like `.xlsx`.
- Plugin venv helpers prefer `bin/python` or `bin/python3` on POSIX.
- Kit stamp refreshed via `assemble-kit.ps1`.

## 2026-09-10 — Homogenize purge / build / kit (no migrations)

- `CLIENT_VERSION` **0.9.20**, `SERVER_VERSION` **0.9.14**.
- Retention purge: drop always-zero `audit_logs` / `snapshots` stats and dead
  audit-deletion helpers; `hard_purge_*` / `purge_expired_automation_rules`
  no longer pretend to remove audit history (journal stays permanent).
- Bootstrap schema: remove unused `file_blob` BYTEA table (NAS paths only).
  Fresh empty DB required — no runtime migrations.
- Client cleanup: removed deprecated widget row-action helpers, obsolete
  folder-tree preload no-op, one-shot mixin extract scripts, and unused
  `storage_key_for_platform`. Build hidden imports cover list-action
  delegate, spreadsheet export, and `subprocess_env`.
- `.gitignore`: ignore `build/cache/`, `build/client/`, `plugins/dist/`.
- Kit stamp refreshed via `assemble-kit.ps1`.

## 2026-09-10 — Spreadsheet subtype import (client); SDK stays read-only

- Desktop: create a subtype with optional Excel/CSV row import (openpyxl).
- Plugins cannot import or write: SDK blocks `import_*`, `create_*`, team
  name-part lookups (`list_team_member_name_parts`), etc.; server
  `PLUGIN_READONLY_OPS` unchanged (read-only).
- Kit docs (GUIDE / SECURITY / DEVELOPMENT) clarify Forbidden list.
- No database migrations — fresh empty DB only (`core/db/schema.py`).

## 2026-09-09 — Client 0.9.19 (client-only bump)

- `CLIENT_VERSION` bumped to **0.9.19** (`SERVER_VERSION` stays **0.9.13**).
- Update helper runs from a staged ``.nr_update_runtime_*`` copy of ``host_python``
  (avoids missing ``python311.zip`` under ``*_new`` / Desktop sync).
- Verify ``python311.zip`` is present and readable before launching the helper.

## 2026-09-08 — Client 0.9.18 (client-only bump)

- `CLIENT_VERSION` bumped to **0.9.18** (`SERVER_VERSION` stays **0.9.13**).
- Windows update: no PowerShell lock probe; helper is `pythonw` only;
  no console windows during apply / relaunch.

## 2026-09-08 — Client 0.9.17 (client-only bump)

- `CLIENT_VERSION` bumped to **0.9.17** (`SERVER_VERSION` stays **0.9.13**).

## 2026-09-08 — Client 0.9.16

- `CLIENT_VERSION` bumped to **0.9.16** (`SERVER_VERSION` stays **0.9.13**).
- Client updates: sha256 only (no HMAC); continuous Update progress animation;
  Windows update helper uses `pythonw` (no console flash).
- Fresh bootstrap schema without `client_release.signature`.

## 2026-09-08 — Fresh bootstrap (no migrations)

- Confirmed: no Alembic / `migrate_*` / `deploy/patch_*.sql`. Schema is
  bootstrap-only (`core/db/schema.py`). Local DB + file storage reset to empty.
- `client_release.signature` column removed from bootstrap DDL (HMAC gone;
  integrity remains sha256).

## 2026-09-08 — Client updates without HMAC

- Packaged client updates verify **sha256** only. The shared HMAC key /
  `client_release_hmac.key` / `NR_CLIENT_RELEASE_HMAC_KEY` path was removed
  (a key file next to the exe is not a secret).

## 2026-09-08 — Client 0.9.15 (client-only bump)

- `CLIENT_VERSION` bumped to **0.9.15** (`SERVER_VERSION` stays **0.9.13**).

## 2026-09-08 — Client 0.9.14 (client-only bump)

- `CLIENT_VERSION` bumped to **0.9.14** (`SERVER_VERSION` stays **0.9.13**).
- No API / schema / kit stamp change; rebuild + publish the packaged client zip.

## 2026-09-08 — Packaged client updates, no migrations

- Administrators publish Windows/macOS client zips from **Home → Publish client…**
  (NAS history keeps the last 5 builds per OS). Workstations apply them via
  **Update client…** / **Previous client…** (sha256, preserve `plugins/`,
  atomic `*_new` / `*_old` swap).
- `CLIENT_VERSION` and `SERVER_VERSION` are separate constants (both **0.9.13**
  for this release). Build embeds `client_manifest.json`.
- Retention purge behaviour unchanged: finished runs write `PURGE` in the Audit
  log; daily time remains configurable on Home (default **23:59**).
- Kit stamp refreshed via `assemble-kit.ps1`. Schema remains bootstrap-only
  (`core/db/schema.py`). No runtime migration layer.

## 2026-09-03 — Team tab reload, no migrations

- The Team tab no longer flashes a full “Loading…” rebuild when other tables
  change on the server. Record edits refresh entity tabs incrementally; the
  member list reloads only when team membership actually changes.
- App version bumped to **0.9.12**; kit stamp refreshed via `assemble-kit.ps1`.
- No runtime migration layer (bootstrap DDL in `core/db/schema.py` only).

## 2026-09-02 — Purge audit log, Team ID privacy, no migrations

- Each finished retention purge (Home or daily 23:59) writes a `PURGE` row
  in the Audit log (`table_name=database`). Skipped concurrent runs do not.
  Clients cannot forge `PURGE` via `/invoke`. The journal and revision
  snapshots stay permanent.
- Team tab hides **ID**, **Role**, and **Permissions** columns unless the
  signed-in user is an administrator.
- Schema remains bootstrap-only (`core/db/schema.py`). No runtime migration
  layer, Alembic, `migrate_*`, or `deploy/patch_*.sql`.
- App version bumped to **0.9.11**; kit stamp refreshed via `assemble-kit.ps1`.
- Packaged client hidden imports cover `ui_zones` and `user_privacy`.

## 2026-08-31 — Plugin button row width

- Buttons that share a row expand equally to fill the group-box width, with
  centered labels. Stacked single-button rows also span the full width.
- App version bumped to **0.9.10**; kit stamp refreshed via `assemble-kit.ps1`.
- No runtime migration layer (bootstrap DDL in `core/db/schema.py` only).

## 2026-08-31 — Plugin button rows

- Each plugin group box can mix **side-by-side** and **stacked** buttons.
  `add_button(..., new_row=True)` starts a new row; `new_row=False` keeps the
  button on the current row. When omitted, toolbar and Home stay on the same
  row; Information / Related / Plugin panel stack.
- App version bumped to **0.9.9**; kit stamp refreshed via `assemble-kit.ps1`.
- No runtime migration layer (bootstrap DDL in `core/db/schema.py` only).

## 2026-08-31 — Retention purge, actions, plugin toolbar

- Concurrent Home Purge and daily 23:59 jobs share a PostgreSQL advisory lock;
  a second caller is skipped (`skipped=1`) instead of overlapping deletes.
- Reference scrubbing now includes **soft-deleted** tables/subtypes/attributes
  and reports `references_scrubbed`. Multi-reference and table-level
  automatic-action rules are included in expired-rule cleanup.
- Folder trash `IN` lists are chunked; nested table row hard-deletes commit in
  chunks; empty `deleted_at` values are ignored. Home confirmation uses the
  **saved** retention policy (not an unsaved spin-box value).
- Schema is created once on an empty database (`core/db/schema.py`). Leftover
  compatibility with older databases has been removed.
- Automatic actions can trigger from **multi-reference** fields (still one
  chosen target). The Actions editor only offers **table-level** attributes
  (not subtype fields). A run that cannot finish raises; the editor was
  sped up for create / edit / delete.
- Entity-tab **toolbar** launchers stay visible for `selection_mode = optional`
  after a click or row select (host buttons restored when a signature skip
  would otherwise leave the zone empty).
- Plugin `add_button` on a zone that is not on the current tab (e.g. `ZONE_HOME`
  on a table tab) is skipped instead of aborting the plugin. New manifest
  `placement = "all"` runs on table tabs and the Home tab.
- App version bumped to **0.9.8**; kit stamp refreshed via `assemble-kit.ps1`.
- No runtime migration layer (bootstrap DDL in `core/db/schema.py` only).

## 2026-08-28 — One project folder named after the plugin

- The downloaded kit **is** the plugin project: name the folder after the plugin
  id and edit it in place. SDK, `setup-dev`, and `prepare-publish` stay at the
  root — there is **no** nested `dev-kit/` subdirectory.
- **Download for editing** merges catalog sources onto the kit in that same
  flat folder so you can run and **Import plugin to database…** from `publish/`.
- Packaged client hidden imports cover `dev_kit_local` (flat extract / merge).
- App version bumped to **0.9.7**; kit stamp refreshed via `assemble-kit.ps1`.
- No runtime migration layer (bootstrap DDL in `core/db/schema.py` only).

## 2026-08-19 — Incremental audit log, background tab preload, build/DevKit sync

- Audit log tab no longer rebuilds the full journal on every remote change:
  after the first load, the client fetches only rows newer than the last known
  id (`since_id`) and prepends them. Search still filters in memory. Older
  servers without `since_id` fall back to a full fetch.
- Hidden tabs (tables, Tree, Team, Tables, Audit log) preload in the
  background after login so the first click does not flash a loading state.
- Retention purge is unchanged: the global `audit_log` and linked revision
  snapshots stay **permanent**; daily automatic purge stays at **23:59** local
  time (no run at API startup). Incremental audit fetch is safe because purge
  never deletes those rows.
- Packaged client hidden imports already cover `logs_tab`, `app_startup`
  preload, Date/Time history columns, and `table_utils` prepend.
- App version bumped to **0.9.6**; kit stamp refreshed via `assemble-kit.ps1`.
- No runtime migration layer (bootstrap DDL in `core/db/schema.py` only).

## 2026-08-15 — Permanent audit log, purge 23:59, tab flicker, build/DevKit sync

- Retention purge **never** deletes the global `audit_log` or linked revision
  snapshots (`entity_revision`). Home Purge confirmation and summary state that
  the audit log is kept; per-record `entity_record_history` still goes with the
  purged row.
- Daily automatic purge stays at **23:59** local time (no run at API startup).
  The scheduler constant had drifted to 03:59; it is restored and covered by a
  unit test. Manual Home Purge is unchanged.
- First open of a tab after launch no longer flashes the list/info panels
  (first-show freeze). Toggling **Show deleted** no longer rebuilds the info
  panel in a way that blinks.
- History tables split **Date** and **Time** (seconds, no milliseconds) in
  entity tabs, Audit log, schema history, and automatic-action history.
- Packaged client hidden imports cover `startup_progress`, `time_select`,
  `logs_tab`, and `schema_history_panel`.
- App version bumped to **0.9.5**; kit stamp refreshed via `assemble-kit.ps1`.
- No runtime migration layer (bootstrap DDL in `core/db/schema.py` only).

## 2026-08-11 — UI homogeneity, purge confirmation, build/DevKit sync

- Desktop UI pass: shared push-button theme on the app stylesheet; order
  buttons (`↑`/`↓`) and `QDialogButtonBox` actions use common helpers so
  dialogs/tabs match the same look.
- List option / automation rule lists use the theme selection blue; plugin
  list highlight uses the accent token; transfer Cancel radius aligned.
- Home **Purge** uses the themed confirmation dialog and correctly states that
  abandoned upload/open temps use a **fixed 24-hour** age (not `retention_days`).
- No runtime migration layer (bootstrap DDL in `core/db/schema.py` only).
- App version bumped to **0.9.4**; kit stamp refreshed via `assemble-kit.ps1`.

## 2026-08-10 — Always-on diagnostic logs (client + plugin launch)

- Desktop client always writes **`client.log`** next to the executable (last
  session only; overwrite each launch). No env var required; disable with
  `NR_CLIENT_LOG=0`.
- Client log includes session header (version/OS/paths/env), stdout+stderr,
  logging, Python/Qt warnings, uncaught exceptions (main + threads),
  faulthandler, and connection/startup events.
- Plugin `launch_script` writes a richer
  `.plugin_script_launch.log` (header + child stdout/stderr,
  `PYTHONFAULTHANDLER` / `PYTHONWARNINGS`, unbuffered `-u`).
- Packaged build copies on-disk `neurorehab_plugin` into `_internal/` after
  COLLECT (`install_packaged_plugin_sdk`) so plugin workers can sync the SDK.
- App version bumped to **0.9.3**; kit stamp refreshed via `assemble-kit.ps1`.

## 2026-08-10 — English-only authoring rule

- Dev-kit docs now require **English for all plugin-authored text**:
  `plugin.toml` name/description, UI strings, comments, docstrings, and
  plugin docs (see GUIDE.md — Language).
- Starter `main.py` / `plugin.toml` remind authors to keep wording in English.
- Checklist entry added in SECURITY.md; DEVELOPMENT.md important rules updated.

## 2026-08-10 — Client log next to the program

- Optional client debug log (`NR_CLIENT_LOG=1`) writes `client.log` **next to the
  executable** (or project root in dev), no longer under `%LOCALAPPDATA%` /
  Application Support.
- Plugin `launch_script` capture remains
  `plugins/cache/<plugin_id>/.plugin_script_launch.log` (next to the install).
- Retention purge docs clarify that these workstation-local log files are
  **not** part of server retention purge.
- App version bumped to **0.9.2**; kit stamp refreshed via `assemble-kit.ps1`.

## 2026-08-10 — Retention purge hardening, no migrations, build/DevKit sync

- Retention purge hard-deletes expired folder trees **including nested child
  files** (unlink NAS blobs before FK CASCADE) so orphan storage cannot remain
  after a folder trash purge.
- Hard-purging a soft-deleted table now cleans nested subtype/attribute audit
  history before the `entity_def` row is removed.
- API startup uses FastAPI **lifespan** (replacing deprecated `on_event`) while
  still running retention purge on a daemon thread.
- Confirmed: **no runtime migration layer** (bootstrap DDL in `core/db/schema.py`
  only; no Alembic / `migrate_*` / `deploy/patch_*.sql`).
- Remaining French code comments translated to English; Home retention help and
  deploy docs updated.
- Client PyInstaller hidden imports explicitly include `help_tip` /
  `help_texts` / `confirmation_dialog` / `soft_delete`.
- App version bumped to **0.9.1**; kit stamp refreshed via `assemble-kit.ps1`.

## 2026-08-05 — Transfer cancel, close guard, atomic downloads

- Desktop transfers expose **Cancel** on the progress panel (with a confirmation
  dialog); closing the app while a transfer runs asks for confirmation
  (**Quit and cancel** / **Keep working**).
- Cooperative `CancellationToken` aborts dedicated HTTP upload/download sockets.
- Downloads write to a `.nr-partial` file then rename atomically; cancel/error
  removes the partial. Cancelled uploads leave no finalized NAS blob; leftover
  server spools stay under retention purge / upload `finally` cleanup.
- Parallel multi-file transfers abort siblings when cancel is requested.
- Packaged client build includes `client.transfer_cancel` /
  `client.transfer_parallel` as explicit hidden imports.

## 2026-08-05 — Build/runtime cleanup, purge perf, no legacy patches

- Removed legacy one-shot SQL patches under `deploy/patch_*.sql` and all
  runtime schema patching. `core/db/schema.py` is the single bootstrap source.
- Reduced duplicate backend computations in form/history/detail bundles by
  reusing resolved field lists, team-member options, and label maps inside one
  request.
- Retention purge hard-deletes expired **audit-adjacent categories in batch SQL**
  (file versions, folder trash) and scrubs dangling references once per
  expired-record set; hard deletes commit in chunks. The global `audit_log`
  itself is **not** deleted (made permanent later; see 2026-08-15). Stale NAS
  `.tmp` upload spools (including after cancelled uploads) remain covered by
  the temp purge.
- Build helpers now de-duplicate hidden imports while preserving order to keep
  PyInstaller analysis stable and avoid redundant module scanning.
- Desktop transfer progress panel (upload/download) is fully English: `B/KB/MB`,
  `Speed` / `Remaining`, and upload status messages.

## 2026-07-27 — Plugins tab Last used / Last used by

- Plugins tab columns **Last used** / **Last used by** show
  `plugin_package.last_used_at` and who last launched the plugin.
- **Last used by** displays **First name** then **Last name** from the Team
  profile (`prenom` / `nom`), never the PostgreSQL login.
- Updated when a plugin `run()` starts, when a **tab-zone button** is clicked,
  or when the plugin calls `/plugin/invoke`. Script-only plugins (no DB access)
  are covered via host launch / button clicks.
- Host endpoint: `POST /api/v1/plugins/{id}/last-used` (`can_use_plugins`).
  Not part of the plugin SDK surface; SDK also blocks `touch_*` ops client-side.
- Columns are part of the bootstrap schema in `core/db/schema.py`. Retention
  purge does **not** remove unused plugins — use **Delete** on the Plugins tab.

## 2026-07-24 — Plugins next to the packaged exe

- Packaged client stores `plugins/` (cache, venvs, settings) **next to the
  executable** instead of AppData. Deleting the install folder removes local
  plugin data. Falls back to OS user-data if the install dir is not writable.

## 2026-07-24 — Folder trash (soft-delete) + purge counters

- Folder-field **files and folders** are soft-deleted (`deleted_at`) and
  restorable in the client via **Show deleted items** / **Restore**.
- `PluginApi.list_folders` / `list_files` return **active** items by default;
  pass `only_deleted=True` to inspect trash (read-only).
- New `PluginApi.get_folder(folder_id)`.
- Retention purge also hard-deletes expired trash folder items
  (`folder_files` / `folders` stats). Columns/indexes are in `schema.py`.

## 2026-07-24 — Multi-reference attributes, purge scrub, no migrate_*

- New attribute type **`multi_reference`** (multi-select references / team
  members). Single-reference automations are unchanged.
- Incoming / outgoing reference APIs and UI refresh helpers include multi-
  reference array values.
- Retention **hard purge** clears dangling single- and multi-reference ids
  from other records before deleting a purged row.
- Runtime `migrate_*` helpers fully removed; schema remains bootstrap-only
  (`CREATE TABLE IF NOT EXISTS`).

## 2026-07-23 — Download permission, no runtime migrations

- Team permission **`can_download_files`**: download record attachments locally
  (including **Download for edit…** / **Replace…**) and download the shared
  plugin development kit (`Plugins → Download dev-kit…`).
- Server schema is bootstrap-only (`core/db/schema.py`); runtime `migrate_*`
  patches were removed. Fresh DBs get full DDL from the bootstrap script.
- Retention purge startup log reports all purge categories (rows, schema,
  automations, file versions, audit, orphans, temps).

## 2026-07-23 — Retention purge covers file versions and temps

- Retention purge hard-deletes archived file versions past `retention_days`,
  then removes orphan NAS files and stale ``.tmp`` spools (24h).
- Home Purge summary reports `file_versions` and `temp_files` counts.

## 2026-07-22 — Schema manage bundle, PG pool, attribute edit

- Desktop **Edit attribute** for table and subtype fields; structural edits are
  blocked when the table / subtype already has active records (UI + server).
- New `load_schema_manage_bundle` (client allowlist only — not exposed to plugins)
  aggregates variants, fields, soft-deleted rows, and `has_active_records` flags.
- API process-wide PostgreSQL pool (`NR_PG_POOL_SIZE` / `NR_PG_POOL_TIMEOUT`).
- Desktop `RemoteDatabase.invoke_batch` (max 50) for multi-op round-trips.
- Table settings Restore toggle uses CrossToggle; reference-target row hides
  correctly when the field type is not Reference.

## 2026-07-22 — Schema soft-delete, Tree zoom, Actions UI

- Soft-delete / restore for **table and subtype attributes** (history on parent
  table / subtype); purge counts include attribute rows.
- Tables tab: click empty area in the table list to clear selection.
- Tree tab: Zoom − / Zoom + / 100%, Ctrl+wheel zoom down to 10%.
- Automatic actions: Then → Action no longer offers « Update the current row »
  (`update_source`); existing rules still run / open for edit.
- Invoke entity-access: ops that take a decoded `EntityRecord` (e.g.
  `record_display_label`) resolve permissions correctly.
- Plugin readonly scope handles `record_display_label` with EntityRecord args.

## 2026-07-21 — Automatic actions & security

- SDK continues to block all automatic-action mutations and history ops
  (`save_variant_automation_rules`, `list_automation_rule_*`, `preview_*`, …).
- Server `PLUGIN_READONLY_OPS` does **not** include automation ops (final gate).
- App-side: fine-grained `can_create_actions` / `can_edit_actions` /
  `can_delete_actions`; Actions UI uses a dedicated editor window; rule history
  is stored via `/invoke` with rich audit details.
- Retention purge also removes expired soft-deleted automation rules.

## Desktop client

- English Plugins tab: **Favorites** / **Other plugins** sections.
- Machine-scoped local install (`machine_settings.json`, `plugins/cache/`, `plugins/venvs/`).
- Per-user favorites on the server (`GET/PUT /api/v1/plugins/favorites`).
- **Download dev-kit…** — downloads `assets/dev-kit.zip` from the API and extracts
  `neurorehab-dev-kit/` to a local folder (Documents by default).
- **Publish dev-kit to server…** (admins) — uploads the kit zip to NAS storage.
- Forced dark theme, high-contrast zones, separate login address/port fields.
- Entity tabs show **“Loading data…”** while the list bundle loads.

## Server API

- `GET /api/v1/plugins/dev-kit` — download kit zip (`can_download_files` or
  plugin install/use/publish/delete rights).
- `GET /api/v1/plugins/dev-kit/status` — `{ available, storage_key }`.
- `POST /api/v1/plugins/dev-kit` — publish/replace kit (`can_publish_dev_kit`).

## Plugin SDK

- Worker subprocess model with keep-alive HTTP and `invoke_batch()` (max 50 ops).
- `window_builder_is_alive()`, `button_style`, `pump_gui_events()`.
- Read-only API enforced by SDK and server whitelist (no automation-rule ops).

## Maintainers

```powershell
cd plugins
.\assemble-kit.ps1   # sync SDK + VERSION + plugins/dist/neurorehab-dev-kit.zip
```

Then **Plugins → Publish dev-kit to server…** (or copy the zip to
`FILE_STORAGE_DIR/assets/dev-kit.zip`).
