#!/usr/bin/env python3
"""One-time local OAuth 2.0 (PKCE + DCR) setup helper for the Noca Remote Agent skill.

Run this ONCE on your computer (macOS, Linux, or Windows with Python 3.9+):
    python3 noca_auth_setup.py

It opens your browser to sign in to Noca via OAuth, exchanges the code for a
refresh_token, verifies access to https://app.noca.ai/mcp, and prints a single
`noca1:...` value to save as the `NOCA_MCP_AUTH` secret in Antigravity
(Project Settings > Environment > Environment variables, or the credential card).
"""

from __future__ import annotations

import argparse
import base64
import hashlib
import http.server
import json
import secrets
import socket
import sys
import urllib.error
import urllib.parse
import urllib.request
import webbrowser
from typing import Any

DEFAULT_MCP_URL = "https://app.noca.ai/mcp"


def _b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def _http_json(url: str, data: bytes | None = None, headers: dict[str, str] | None = None) -> dict[str, Any]:
    req = urllib.request.Request(
        url,
        data=data,
        method="POST" if data is not None else "GET",
        headers={"Accept": "application/json", **(headers or {})},
    )
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        body = exc.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"HTTP {exc.code} from {url}: {body[:400]}") from None


def _discover_oauth(mcp_url: str) -> dict[str, Any]:
    parsed = urllib.parse.urlparse(mcp_url)
    origin = f"{parsed.scheme}://{parsed.netloc}"
    path = parsed.path.rstrip("/")

    # RFC 9728 Protected Resource Metadata
    prm_url = f"{origin}/.well-known/oauth-protected-resource{path}"
    prm = _http_json(prm_url)
    auth_server = prm.get("authorization_servers", [mcp_url])[0]

    # RFC 8414 Authorization Server Metadata (path insertion)
    as_parsed = urllib.parse.urlparse(auth_server)
    as_origin = f"{as_parsed.scheme}://{as_parsed.netloc}"
    as_path = as_parsed.path.rstrip("/")
    meta_url = f"{as_origin}/.well-known/oauth-authorization-server{as_path}"
    return _http_json(meta_url)


def _pick_free_port(preferred: int) -> int:
    if preferred:
        return preferred
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return int(s.getsockname()[1])


def main() -> int:
    parser = argparse.ArgumentParser(description="One-time Noca MCP OAuth setup for Remote Agents.")
    parser.add_argument("--mcp-url", default=DEFAULT_MCP_URL, help=f"MCP URL (default: {DEFAULT_MCP_URL})")
    parser.add_argument("--host", default="localhost", help="Loopback callback host (default: localhost)")
    parser.add_argument("--port", type=int, default=0, help="Loopback callback port (0 = auto)")
    args = parser.parse_args()

    print(f"Discovering OAuth metadata for {args.mcp_url}...")
    meta = _discover_oauth(args.mcp_url)
    auth_ep = meta["authorization_endpoint"]
    token_ep = meta["token_endpoint"]
    reg_ep = meta.get("registration_endpoint")
    if not reg_ep:
        raise RuntimeError("Noca OAuth server did not advertise a registration_endpoint.")

    port = _pick_free_port(args.port)
    redirect_uri = f"http://{args.host}:{port}/callback"

    print(f"Registering temporary OAuth PKCE client ({redirect_uri})...")
    reg_payload = json.dumps(
        {
            "client_name": "Antigravity Remote Noca Skill",
            "redirect_uris": [redirect_uri],
            "grant_types": ["authorization_code", "refresh_token"],
            "response_types": ["code"],
            "token_endpoint_auth_method": "none",
        }
    ).encode("utf-8")
    client = _http_json(reg_ep, data=reg_payload, headers={"Content-Type": "application/json"})
    client_id = client["client_id"]
    client_secret = client.get("client_secret", "")

    code_verifier = _b64url(secrets.token_bytes(48))
    code_challenge = _b64url(hashlib.sha256(code_verifier.encode("ascii")).digest())
    state = _b64url(secrets.token_bytes(24))

    auth_params = urllib.parse.urlencode(
        {
            "response_type": "code",
            "client_id": client_id,
            "redirect_uri": redirect_uri,
            "code_challenge": code_challenge,
            "code_challenge_method": "S256",
            "state": state,
        }
    )
    authorize_url = f"{auth_ep}?{auth_params}"

    result: dict[str, str] = {}

    class CallbackHandler(http.server.BaseHTTPRequestHandler):
        def do_GET(self) -> None:
            parsed = urllib.parse.urlparse(self.path)
            if parsed.path != "/callback":
                self.send_response(404)
                self.end_headers()
                return
            qs = urllib.parse.parse_qs(parsed.query)
            result["code"] = (qs.get("code") or [""])[0]
            result["state"] = (qs.get("state") or [""])[0]
            result["error"] = (qs.get("error") or [""])[0]
            result["error_description"] = (qs.get("error_description") or [""])[0]

            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.end_headers()
            msg = (
                "<h2>Noca authorization complete.</h2><p>You can close this tab and return to your terminal.</p>"
                if result["code"]
                else f"<h2>Noca authorization failed: {result['error']}</h2><p>{result['error_description']}</p>"
            )
            self.wfile.write(msg.encode("utf-8"))

        def log_message(self, format: str, *log_args: Any) -> None:
            return

    server = http.server.HTTPServer(("127.0.0.1", port), CallbackHandler)
    print("\nOpening browser to sign in to Noca...")
    print(f"If your browser does not open automatically, visit:\n{authorize_url}\n")
    webbrowser.open(authorize_url)

    while not result:
        server.handle_request()
    server.server_close()

    if result.get("error"):
        raise RuntimeError(f"OAuth error: {result['error']} ({result.get('error_description', '')})")
    if result.get("state") != state:
        raise RuntimeError("OAuth state mismatch; aborting.")
    if not result.get("code"):
        raise RuntimeError("No authorization code received.")

    form: dict[str, str] = {
        "grant_type": "authorization_code",
        "code": result["code"],
        "redirect_uri": redirect_uri,
        "client_id": client_id,
        "code_verifier": code_verifier,
    }
    if client_secret:
        form["client_secret"] = client_secret

    print("Exchanging authorization code for tokens...")
    tokens = _http_json(
        token_ep,
        data=urllib.parse.urlencode(form).encode("utf-8"),
        headers={"Content-Type": "application/x-www-form-urlencoded"},
    )

    refresh_token = tokens.get("refresh_token", "")
    access_token = tokens.get("access_token", "")
    if not access_token:
        raise RuntimeError("Token response did not include an access_token.")

    # Quick smoke test against MCP endpoint
    init_req = urllib.request.Request(
        args.mcp_url,
        data=json.dumps(
            {
                "jsonrpc": "2.0",
                "id": 1,
                "method": "initialize",
                "params": {
                    "protocolVersion": "2025-03-26",
                    "capabilities": {},
                    "clientInfo": {"name": "noca-auth-setup", "version": "1.0.0"},
                },
            }
        ).encode("utf-8"),
        method="POST",
        headers={
            "Content-Type": "application/json",
            "Accept": "application/json, text/event-stream",
            "Authorization": f"Bearer {access_token}",
        },
    )
    with urllib.request.urlopen(init_req, timeout=30) as resp:
        resp.read()
    print("Verified live connection to Noca MCP!\n")

    if not refresh_token:
        print(
            "WARNING: Noca did not return a refresh_token. "
            "You can save the short-lived access token as NOCA_MCP_TOKEN instead."
        )
        return 1

    bundle = {
        "client_id": client_id,
        "refresh_token": refresh_token,
        "token_endpoint": token_ep,
        "mcp_url": args.mcp_url,
    }
    if client_secret:
        bundle["client_secret"] = client_secret

    encoded = "noca1:" + _b64url(json.dumps(bundle, separators=(",", ":")).encode("utf-8"))
    print("=" * 72)
    print("Save the line below as the NOCA_MCP_AUTH secret in Antigravity")
    print("(Settings > Environment > Environment variables, or the credential card):")
    print("=" * 72)
    print(encoded)
    print("=" * 72)
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        raise SystemExit(1)
