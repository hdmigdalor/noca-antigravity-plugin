---
name: noca-apps
description: >-
  Build, update, preview, configure, version, and publish Noca web apps and
  forms through the Noca MCP server. Use when the user asks to create a Noca
  app, portal, or form, edit fields or layouts, preview responsive screens, add
  app variables or URL parameters, inspect or restore app versions, disconnect
  an app event flow, or publish, unpublish, or delete a Noca app. Do not use
  for editing local frontend source code (React, Next.js, HTML/CSS) outside
  Noca.
---

# Building and Managing Noca Apps & Forms

Use the Noca MCP server's **Apps** tools (Builder and Admin groups) to design,
iterate on, preview, and publish Noca web apps and forms.

## 1. Inspect Existing Apps First

Before creating or modifying an app, check what already exists so you reuse IDs
and understand current state:

1. Call `list_apps` to find apps with their IDs, build/published state, and URLs.
2. Call `get_app` on a target app to inspect its pages, variables, live URL,
   builder URL, and attached flows.

## 2. Create or Update an App

- **New app or form**: Call `create_app` with a clear specification of pages,
  form fields, tables, validation rules, and visual structure. If key business
  requirements are missing (target audience, required fields, destination
  system), ask concise clarifying questions rather than inventing them.
- **Incremental UI edits**: Call `update_app` to adjust fields, pages, copy, or
  layout without starting over.
- **State and deep links without rebuilding UI**:
  - Use `set_app_variable` to add or update an app-level variable.
  - Use `set_app_url_parameter` to expose a URL-enabled parameter (for example,
    passing a record ID or campaign code into a form link).

## 3. Preview and Test Before Going Live

1. Call `get_app_preview` to inspect desktop, tablet, and mobile screenshots of
   the draft app and flag layout or copy issues to the user.
2. If the app submits data or triggers button actions, coordinate with the
   `/noca-flows` workflow and run `test_flow` with sample inputs to verify
   end-to-end behavior before publishing.
3. Share the builder URL from `get_app` so the user can review details directly
   in Noca if desired.

## 4. Admin Lifecycle Actions (Confirmation Required)

All Admin actions require explicit user confirmation in chat after summarizing
the app name, ID, and exact impact:

- `publish_app` — Publishes the app and its linked flows to the live URL.
  Verify previews and connected flows are validated first.
- `unpublish_app` — Takes a live app offline.
- `list_app_versions` (read-only) and `restore_app_version` (confirm first) —
  Inspect saved versions and roll a draft back to a known-good snapshot.
- `disconnect_app_flow` — Unlinks a single app event from its backing flow
  without deleting the flow itself.
- `delete_app` — Soft-deletes an app; always confirm explicitly and remind the
  user which live URL or linked flows will be affected.

## Tool Quick Reference

| Tool | Group | Purpose |
| :--- | :--- | :--- |
| `list_apps` | Builder | List web apps with IDs, state, and URLs |
| `get_app` | Builder | Inspect pages, variables, build/publish state, and URLs |
| `create_app` | Builder | Create a web app or form UI from a prompt |
| `update_app` | Builder | Modify fields, pages, layout, and copy |
| `get_app_preview` | Builder | Capture desktop, tablet, and mobile screenshots |
| `set_app_variable` | Builder | Configure an app variable without rebuilding UI |
| `set_app_url_parameter` | Builder | Configure a URL-enabled app parameter |
| `publish_app` | Admin | Publish the app and its backing flows live |
| `unpublish_app` | Admin | Take a live app offline |
| `list_app_versions` | Admin | List saved versions of an app |
| `restore_app_version` | Admin | Restore a saved version into the draft |
| `disconnect_app_flow` | Admin | Disconnect one app event from its flow |
| `delete_app` | Admin | Soft-delete an app (confirm explicitly) |
