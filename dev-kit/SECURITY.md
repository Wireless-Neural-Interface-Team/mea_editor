# Security — NeuroRehab plugins

Aligned with client **1.3.0** / server **1.3.0**. Plugin reads use one
token scoped to the tables the signed-in user can view (read-only, same
whitelist, no purge / retention / automation save or history). Button
display does not mint another token.

Plugins are **read-only** extensions. No database write is possible through the
official API or supported server routes.

## Allowed

- Read records, attributes, schemas, files, folders on tables the user can view
- Add / enable / label buttons in authorized host zones only
- Open worker-owned dialogs and fully customizable floating windows
- Export locally (CSV, temp files opened with the OS default app)

## Forbidden

- Create / update / delete / rename rows, schema, or stored files / folders
- Spreadsheet subtype import (Excel/CSV) — desktop client only; not in the SDK
- File / Folder display-name rename — desktop client only (`rename_*` blocked in SDK)
- Automatic actions on tables or subtypes (create/edit/delete rules,
  history listing, previews, `apply_record_field_automations`) — blocked in
  the SDK and absent from `PLUGIN_READONLY_OPS`
- Admin operations (users, backup, purge, …)
- Team/account lookups (`list_app_users`, `list_team_member_combo_items`,
  `list_team_member_name_parts`, …)
- Direct DB or unrestricted API access
- Reading tables the signed-in user cannot view
- Mutating NeuroRehab host chrome beyond zone buttons (no banners, row
  highlights, menus, layouts, or stylesheets on the host)
- **Blocking access to the NeuroRehab client** — long `build_ui()`, tight loops
  without `run_task` / a worker window, or any pattern that expects the host to
  freeze until the plugin finishes (see GUIDE.md — Host responsiveness)

## Protection layers

| Layer | Mechanism |
|-------|-----------|
| SDK | Blocks write prefixes (`create_*`, `import_*`, `purge_*`, `rename_*`, …), team lookups, automation history ops |
| HTTP transport | Only `/api/v1/plugin/*`; keep-alive connection per session |
| Server | `PLUGIN_READONLY_OPS` whitelist (`core/plugin/readonly_ops.py`) — automation ops are **not** listed |
| Invoke | `server/services/invoke_service.py` — plugin mode |
| Session | One read-only JWT per signed-in user (`plugin` audience), scoped to the tables that user can view. Reused for later reads. Button display does not mint another token. Client kwargs cannot widen scope. |
| Worker | **Always** isolated venv subprocess (`python.exe`, piped protocol) — plugin code never runs in the host process |
| Worker children | `subprocess.Popen` defaults `stdin=DEVNULL` so analysis CLIs cannot inherit / block the host IPC pipe |
| Host IPC | Allowlist: `add_button` / `button_set_*` / `clear` only |
| Host UI | IPC wait pumps user input; other plugins can launch concurrently (deferred); hung workers killed + quarantined |
| Publish | `prepare-publish` ships the plugin folder's `plugin.toml` + root `.py` + root packages (`*/__init__.py`) + `requirements.txt` — no SDK (the SDK stays in the unmodified `dev-kit/` next to it) |

The stdin guard applies to `subprocess.Popen` / `subprocess.run` (and the
`plugin_popen` / `plugin_run` helpers). It does **not** cover `os.system`,
`os.popen`, or `asyncio.create_subprocess_*` — avoid those for child CLIs,
or set stdin to `DEVNULL` yourself.

## Author checklist

1. Use only `PluginApi` — no raw HTTP to other routes.
2. Prefer `context.applicable_records` (respects `[[plugin.when]]`).
3. In `run_task`, the worker function must not call `ui.*`.
4. No secrets in published files.
5. Test with a **non-admin** user.
6. Keep `build_ui()` side-effect free and **fast** (see GUIDE.md — Host
   responsiveness / Host refresh). Never block NeuroRehab access.
7. Write **everything in English** (manifest, UI, comments, docs) — see GUIDE.md — Language.

```python
api._invoke("update_entity_record", [1, {}])
# PluginWriteForbiddenError
```
