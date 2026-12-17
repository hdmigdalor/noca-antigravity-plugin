---
name: noca-bots
description: >-
  Create, train, configure, test, validate, and publish Noca AI chatbots
  through the Noca MCP server. Use when the user asks to build a Noca bot,
  update bot greetings or instructions, attach knowledge files or websites,
  connect bot flows or external MCP servers with tool allowlists, test a bot in
  a private conversation, run bot readiness checks, or publish or delete a Noca
  chatbot. Do not use for building custom standalone LLM agents in local code.
---

# Creating and Managing Noca AI Chatbots

Use the Noca MCP server's **Bots** tools (Builder, Data read, and Admin groups)
to build, train, test, and publish Noca chatbots.

## 1. Inspect Existing Bots

1. Call `list_bots` to see existing chatbots in the workspace.
2. Call `get_bot` on a specific bot to review its settings, publication state,
   attached knowledge files, web sources, flows, and MCP configuration.

## 2. Create or Update a Chatbot

- **New bot**: Call `create_bot` with a clear description of the bot's purpose,
  audience, tone, language, and needed actions (Noca can scaffold the supporting
  flows automatically).
- **Profile & behavior updates**: Call `update_bot` to change the bot's name,
  language, greeting, or core instructions.

## 3. Configure Knowledge, Rules, Flows, and External MCP Tools

- **Knowledge & rule files**:
  - `add_bot_file` — Attach a PDF, TXT, or Markdown file as knowledge or rules.
  - `set_bot_instruction` — Create or replace a structured bot rule file.
  - `set_bot_web_source` — Add, update, or remove a public website the bot
    learns from.
- **Action & data-source flows**:
  - `create_bot_flow` — Create a new automation or data-source flow tailored to
    the bot.
  - `set_bot_flow` — Attach, update, or detach an existing flow on the bot.
- **External MCP integrations (least privilege)**:
  - Call `list_bot_mcp_tools` first to see available native MCP integrations
    (for example, Notion, GitHub, Stripe, Airtable, or Google Workspace).
  - Call `set_bot_mcp_server` with an **explicit, minimal tool allowlist** so
    the bot can only call the exact tools its use case requires. Confirm with
    the user before granting write or external-send tools to a public bot.

## 4. Test Privately and Validate Before Publishing

1. Call `start_bot_conversation` and send realistic test prompts (including
   edge cases and out-of-scope questions) using `send_bot_message`.
2. Report the bot's actual replies back to the user and refine instructions,
   sources, or flows as needed.
3. Call `validate_bot` to run Noca's readiness checks and resolve every warning
   or error before publishing.

## 5. Admin Actions (Confirmation Required)

Summarize the bot name, ID, attached knowledge/flows/MCP allowlist, and whether
it is public-facing, then wait for explicit user confirmation before calling:

- `publish_bot` — Makes the chatbot live at its chat URL after passing
  `validate_bot`.
- `delete_bot` — Deletes the chatbot and takes its chat URL offline.

## Tool Quick Reference

| Tool | Group | Purpose |
| :--- | :--- | :--- |
| `list_bots` / `get_bot` | Builder | List bots and inspect settings, sources, and MCP config |
| `create_bot` / `update_bot` | Builder | Create a chatbot or update name, language, greeting, rules |
| `add_bot_file` | Builder | Attach a PDF, TXT, or Markdown knowledge/rule file |
| `set_bot_instruction` | Builder | Create or replace a bot instruction/rule file |
| `set_bot_web_source` | Builder | Add, update, or remove a website knowledge source |
| `list_bot_mcp_tools` | Builder | List available native MCP integrations for bots |
| `set_bot_mcp_server` | Builder | Connect an external MCP server with a tool allowlist |
| `create_bot_flow` / `set_bot_flow` | Builder | Create, attach, update, or detach a bot flow |
| `start_bot_conversation` / `send_bot_message` | Data read | Run private test conversations with a bot |
| `validate_bot` | Builder | Run pre-publish readiness checks |
| `publish_bot` / `delete_bot` | Admin | Publish or delete a chatbot (confirm first) |
