# Noca

Connect Google Antigravity to your [Noca](https://noca.ai) workspace via the hosted Noca MCP Server (`https://app.noca.ai/mcp`). Build and publish Noca web apps, forms, integration workflows, AI chatbots, and document templates, and query live CRM, ERP, and SQL data directly from Antigravity.

## Prerequisites

1. A [Noca](https://app.noca.ai/signup) workspace (Free, Starter, Growth, or Scale plan).
2. Enable the MCP Server inside Noca under **Security & Credentials → MCP Server**, and choose the permission groups you want to allow (**Builder**, **Data read**, **Data write**, **Admin**).
3. Google Antigravity (App, CLI, or IDE).

## Install

### Antigravity CLI

```sh
agy plugin install https://github.com/hdmigdalor/noca-antigravity-plugin
```

Or validate and install from a local clone:

```sh
agy plugin validate --strict ./noca-antigravity-plugin
agy plugin install ./noca-antigravity-plugin
```

### Antigravity App

Open **Customizations → Installed**, choose **Install from GitHub** (or **Local folder**), and provide `https://github.com/hdmigdalor/noca-antigravity-plugin`.

## Authentication (OAuth 2.0)

This plugin uses the hosted Streamable HTTP endpoint at `https://app.noca.ai/mcp` with OAuth 2.0 discovery (`RFC 9728` / `RFC 8414`), PKCE (`S256`), Dynamic Client Registration (`RFC 7591`), and Client ID Metadata Documents (CIMD). No static API key or environment variable is required:

- On first use, Antigravity opens your browser to sign in to Noca and authorize access under your own workspace role.
- If your workspace or OAuth policy restricts redirect URIs, ensure both Antigravity callback URIs are allowed:
  - Local surfaces (App, CLI, IDE): `https://antigravity.google/oauth-callback`
  - Remote Agents: `https://antigravity.google.com/oauth/callback`

## What's Included

| Component | Description |
| :--- | :--- |
| `noca` MCP server | `https://app.noca.ai/mcp` — Noca's 80 MCP tools across apps, bots, flows, documents, connections, and live data |
| `/noca-apps` skill | Create, update, preview (desktop/tablet/mobile), version, and publish Noca web apps and forms |
| `/noca-flows` skill | Build step-by-step workflows, inspect service schemas, validate, test, run, and step-debug recent flow runs |
| `/noca-bots` skill | Create, train (files, web sources, instructions), attach flows/MCP allowlists, privately test, and publish AI chatbots |
| `/noca-documents` skill | Instrument Word templates, place PDF form/e-signature fields, generate AI PDF layouts, and stage flow files |
| `/noca-data` skill | Read live records from Salesforce, Priority ERP, SAP Business One, Dynamics 365, and SQL Server (`query_records`), and manage Noca connections |
| `rules/AGENTS.md` | Always-on safety guardrails enforcing least-privilege permissions, confirmation before writes/publish/delete, and prompt-injection defense |

## Example Prompts

- *"List my Noca apps, flows, and connected business services."*
- *"Build a customer intake form app in Noca and wire a flow to create a Salesforce lead."*
- *"Check recent Noca flow runs and debug any failures step by step."*
- *"Query open Priority ERP orders for Acme Corp and summarize overdue items."*
- *"Create a support chatbot in Noca trained on our help center, test it privately, and run readiness checks."*

## Safety & Governance

- Actions run under your signed-in Noca identity and the permission groups enabled in **Security & Credentials → MCP Server** (**Builder**, **Data read**, **Data write**, **Admin**), following Noca's TRAPS security framework.
- Bundled rules require explicit user confirmation before executing live flows (`run_flow`), publishing/unpublishing, restoring versions, disconnecting flows, changing default connections, or deleting apps, flows, or bots.
- Credentials for external services are never requested in chat — connections always use Noca's secure `request_connection` sign-in flow.

## Links

- Noca MCP Server overview: https://noca.ai/mcp/
- Noca MCP Security guide: https://noca.ai/mcp-security/
- Antigravity Plugin docs: https://antigravity.google/docs/build-plugins/

## License

The plugin manifest, MCP configuration, rules, and skill files in this repository are licensed under the [MIT License](LICENSE). Noca and the Noca logo are trademarks of Noca AI; their inclusion identifies this integration and does not grant a separate trademark license.
