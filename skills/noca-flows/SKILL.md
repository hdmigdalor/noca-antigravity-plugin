---
name: noca-flows
description: >-
  Design, build, validate, test, execute, and debug Noca automation and
  integration workflows through the Noca MCP server. Use when the user asks to
  create or edit a Noca flow, add or update workflow nodes, wire CRM/ERP
  integrations, validate or test a draft flow, run a published flow, check
  recent flow runs, diagnose why a flow failed, or publish, unpublish, restore,
  or delete a flow. Do not use for GitHub Actions, Zapier Zaps, n8n workflows,
  or local shell/Python automation scripts.
---

# Building, Running, and Debugging Noca Flows

Use the Noca MCP server's **Flows** and **Connections** tools to construct
reliable business workflows, inspect execution history, and execute published
automations safely.

## 1. Discover Existing Flows and Service Schemas First

Never guess service names, action identifiers, or input field names:

1. Call `list_flows` and `get_flow` to inspect existing flows before creating a
   duplicate or modifying nodes.
2. Call `list_services` to discover supported integrations and built-in logic
   steps.
3. Call `get_service_actions` and `get_action_schema` to check exact required
   inputs and output fields for each step.
4. Call `lookup_options` when an action expects dynamic picklist values (for
   example, boards, folders, templates, or queues).
5. Call `list_connections` to verify which external accounts are already
   authenticated. If a connection is missing, call `request_connection` so the
   user signs in securely (never ask for raw credentials in chat).

## 2. Build or Update a Flow Step by Step

1. Start a new flow with `create_flow_draft` using the appropriate trigger.
2. Bind authenticated connections using `choose_connection` or
   `select_connection`.
3. Add or refine steps with `add_node`, `update_node`, and `remove_node`.
4. Store shared values or mappings with `set_flow_variable` (and use
   `/noca-documents` tools such as `set_flow_file` and `set_node_template` for
   document steps).

## 3. Validate and Test Before Publishing

1. Always run `validate_flow` after structural changes to catch missing
   triggers, unbound connections, required inputs, or broken references. Fix
   every validation issue before testing.
2. Run `test_flow` with representative sample data to verify the draft flow (or
   the flow behind an app form/button). Warn the user first if any node writes
   to a live external system during testing.

## 4. Debug Recent Runs

When the user asks why a process failed or what happened on a run:

1. Call `list_runs` to inspect recent runs with status, trigger, timing, and
   top-level error messages.
2. Call `get_run` on the failing run ID to walk through each node's inputs,
   outputs, and exact error step by step.
3. Explain the root cause in plain language (for example, an expired connection,
   missing required field, or API rate limit) and propose the concrete fix
   before modifying a live flow.

## 5. Live Execution and Admin Actions (Confirmation Required)

Always summarize the flow name, ID, inputs, and downstream side effects and wait
for explicit user confirmation in chat before calling:

- `run_flow` (Data write) — Executes the **published** version of a flow
  against live systems (creating records, sending emails/signatures, etc.).
- `publish_flow` (Admin) — Activates the draft flow in production. Confirm that
  `validate_flow` passed first.
- `unpublish_flow` (Admin) — Stops a live flow from running.
- `restore_flow_version` (Admin) — Replaces the current draft with an earlier
  saved version.
- `delete_flow` (Admin) — Deletes a flow; check whether any app or bot depends
  on it first.

## Tool Quick Reference

| Tool | Group | Purpose |
| :--- | :--- | :--- |
| `list_flows` / `get_flow` | Builder | Discover flows and inspect full flow state |
| `create_flow_draft` | Builder | Create an empty flow with a trigger |
| `add_node` / `update_node` / `remove_node` | Builder | Add, update, or remove flow steps |
| `set_flow_variable` | Builder | Create or update a flow variable |
| `validate_flow` | Builder | Check triggers, connections, inputs, and references |
| `test_flow` | Builder | Run a draft or app-linked flow with sample data |
| `list_runs` / `get_run` | Data read | List recent runs and step-debug a specific run |
| `run_flow` | Data write | Run the published version of a flow (confirm first) |
| `publish_flow` / `unpublish_flow` | Admin | Publish or unpublish a flow (confirm first) |
| `restore_flow_version` | Admin | Restore a saved version into the draft (confirm first) |
| `delete_flow` | Admin | Delete a flow (confirm first) |
