---
name: noca-documents
description: >-
  Prepare Word and PDF templates, map e-signature and form fields, generate
  AI PDF layouts, and stage files for Noca document workflows through the Noca
  MCP server. Use when the user asks to instrument a DOCX template, place
  fillable or signature fields on a PDF, generate a PDF document layout from
  data, upload or store template files in a Noca flow, or attach a template to
  a document-generation flow step. Do not use for editing local Word/PDF files
  with Python or pandoc outside Noca.
---

# Document Generation, Templates & E-Signature Setup in Noca

Use the Noca MCP server's **Documents and files** tools (Builder group) to turn
templates and data into automated quotes, contracts, invoices, and e-signature
packages inside Noca flows.

## 1. Stage or Request Required Files

Before mapping a template or attaching it to a flow node:

- If the user needs to supply a DOCX template, PDF, logo, or attachment, call
  `request_app_files` to present an upload card.
- Use `upload_app_file` to stage a file for use in a flow.
- Use `set_flow_file` to store an uploaded file as a named flow file variable
  so downstream steps can reference it cleanly.

## 2. Choose the Right Document Approach

Pick the tool that matches the user's starting asset:

1. **Word template (`.docx`)** — Call `instrument_word_template` to convert a
   Word document into a Noca template and map every placeholder (for example,
   customer name, line items, totals, dates) to upstream flow data.
2. **Existing PDF (fillable form or e-signature)** — Call `place_pdf_fields` to
   locate and map text, checkbox, date, and signature fields on the PDF.
3. **No template file** — Call `generate_pdf_layout` to create a structured,
   AI-generated PDF layout directly from the flow's data schema.

## 3. Attach to the Flow and Verify

1. Call `set_node_template` to bind the uploaded or instrumented template to
   the target document-generation or e-signature step in the flow.
2. Use `validate_flow` and `test_flow` (from `/noca-flows`) with sample CRM/ERP
   data to confirm every placeholder resolves cleanly and no blank or misaligned
   fields appear.
3. **Never trigger live document sends or e-signature requests without explicit
   user confirmation**: before calling `run_flow` (Data write) or `publish_flow`
   (Admin), show the recipient names/emails, template name, and connected
   systems and wait for approval.

## Tool Quick Reference

| Tool | Group | Purpose |
| :--- | :--- | :--- |
| `request_app_files` | Builder | Show an upload card for templates, assets, or attachments |
| `upload_app_file` | Builder | Stage a file for use in a flow |
| `set_flow_file` | Builder | Store an uploaded file as a flow file variable |
| `instrument_word_template` | Builder | Convert a DOCX into a mapped Noca template |
| `place_pdf_fields` | Builder | Find and map form/signature fields on a PDF |
| `generate_pdf_layout` | Builder | Generate an AI PDF layout from data with no template |
| `set_node_template` | Builder | Attach an uploaded template to a flow document step |
