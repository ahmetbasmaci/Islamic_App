#!/usr/bin/env python3
"""Ensure an active iOS App Store provisioning profile exists for BUNDLE_ID
and is bound to the Apple Distribution certificate installed in the keychain.

Reads credentials from Codemagic App Store Connect integration environment vars:
  APP_STORE_CONNECT_ISSUER_ID
  APP_STORE_CONNECT_KEY_IDENTIFIER
  APP_STORE_CONNECT_PRIVATE_KEY
  BUNDLE_ID
"""

from __future__ import annotations

import base64
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

import jwt

API_BASE = "https://api.appstoreconnect.apple.com/v1"


def normalize_serial(serial: str) -> str:
    return serial.replace(":", "").replace(" ", "").lstrip("0").upper()


def get_keychain_distribution_serials() -> set[str]:
    """Return normalized hex serial numbers of Apple/iPhone Distribution certs in keychain."""
    if sys.platform != "darwin":
        return set()
    proc = subprocess.run(
        ["security", "find-certificate", "-a", "-p"],
        capture_output=True,
        text=True,
        check=False,
    )
    pem_blocks = re.findall(
        r"-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----",
        proc.stdout,
        flags=re.DOTALL,
    )
    serials: set[str] = set()
    for pem in pem_blocks:
        info = subprocess.run(
            ["openssl", "x509", "-noout", "-subject", "-serial"],
            input=pem,
            capture_output=True,
            text=True,
            check=False,
        )
        out = info.stdout
        if "Distribution" not in out:
            continue
        m = re.search(r"serial=([0-9A-Fa-f:]+)", out)
        if m:
            serials.add(normalize_serial(m.group(1)))
    return serials


def make_jwt(issuer_id: str, key_id: str, private_key: str) -> str:
    now = int(time.time())
    payload = {
        "iss": issuer_id,
        "iat": now,
        "exp": now + 900,
        "aud": "appstoreconnect-v1",
    }
    token = jwt.encode(
        payload,
        private_key,
        algorithm="ES256",
        headers={"kid": key_id, "typ": "JWT"},
    )
    return token if isinstance(token, str) else token.decode("utf-8")


def api_request(token: str, method: str, path: str, body: dict | None = None) -> dict:
    url = path if path.startswith("http") else f"{API_BASE}{path}"
    data = json.dumps(body).encode("utf-8") if body is not None else None
    req = urllib.request.Request(
        url,
        data=data,
        method=method,
        headers={
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/json",
            "Accept": "application/json",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        err_body = exc.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"App Store Connect API {method} {path} failed ({exc.code}): {err_body}") from exc


def main() -> int:
    issuer_id = os.environ.get("APP_STORE_CONNECT_ISSUER_ID", "").strip()
    key_id = os.environ.get("APP_STORE_CONNECT_KEY_IDENTIFIER", "").strip()
    private_key = os.environ.get("APP_STORE_CONNECT_PRIVATE_KEY", "").strip()
    bundle_id = os.environ.get("BUNDLE_ID", "").strip()

    if not all([issuer_id, key_id, private_key, bundle_id]):
        print("ERROR: Missing required App Store Connect or BUNDLE_ID environment variables.", file=sys.stderr)
        return 1

    if private_key.startswith("@file:"):
        private_key = Path(private_key[len("@file:"):]).read_text(encoding="utf-8").strip()
    elif private_key.startswith("@env:"):
        private_key = os.environ.get(private_key[len("@env:"):], "").strip()
    elif os.path.isfile(private_key):
        private_key = Path(private_key).read_text(encoding="utf-8").strip()
    elif "BEGIN PRIVATE KEY" not in private_key:
        try:
            decoded = base64.b64decode(private_key).decode("utf-8").strip()
            if "BEGIN PRIVATE KEY" in decoded:
                private_key = decoded
        except Exception:
            pass
    private_key = private_key.replace("\\n", "\n")

    local_serials = get_keychain_distribution_serials()
    print(f"Found {len(local_serials)} Distribution certificate(s) in local keychain: {sorted(local_serials)}")

    token = make_jwt(issuer_id, key_id, private_key)

    # 1. Resolve Bundle ID resource
    encoded_bid = urllib.parse.quote(bundle_id, safe="")
    bundle_resp = api_request(token, "GET", f"/bundleIds?filter[identifier]={encoded_bid}&limit=50")
    bundle_res = next(
        (b for b in bundle_resp.get("data", []) if b.get("attributes", {}).get("identifier") == bundle_id),
        None,
    )
    if not bundle_res:
        print(f"ERROR: Bundle ID '{bundle_id}' not found on Apple Developer Portal.", file=sys.stderr)
        return 1
    bundle_res_id = bundle_res["id"]
    print(f"Matched Bundle ID resource: {bundle_id} (id={bundle_res_id})")

    # 2. Resolve matching Apple Distribution certificate resource
    cert_resp = api_request(
        token,
        "GET",
        "/certificates?filter[certificateType]=DISTRIBUTION,IOS_DISTRIBUTION&limit=50",
    )
    certs = cert_resp.get("data", [])
    matched_cert = None
    if local_serials:
        for c in certs:
            c_serial = normalize_serial(c.get("attributes", {}).get("serialNumber", ""))
            if c_serial in local_serials:
                matched_cert = c
                break
    elif certs:
        # Pick the newest Distribution certificate (zad_almumin_dist created in Codemagic)
        certs_sorted = sorted(
            certs,
            key=lambda c: c.get("attributes", {}).get("expirationDate", ""),
            reverse=True,
        )
        matched_cert = certs_sorted[0]
        print(
            "Selected newest Apple Distribution certificate: "
            f"name={matched_cert['attributes'].get('name')} "
            f"expires={matched_cert['attributes'].get('expirationDate')}"
        )
    if not matched_cert:
        print("ERROR: No matching Apple Developer Distribution certificate found.", file=sys.stderr)
        return 1
    cert_res_id = matched_cert["id"]
    cert_serial = matched_cert["attributes"].get("serialNumber", "")
    print(f"Matched Distribution certificate: id={cert_res_id} serial={cert_serial}")

    # 3. Check for existing ACTIVE IOS_APP_STORE profile matching both bundle_id and cert
    profiles_resp = api_request(
        token,
        "GET",
        "/profiles?filter[profileType]=IOS_APP_STORE&filter[profileState]=ACTIVE&include=bundleId,certificates&limit=50",
    )
    chosen_profile = None
    for prof in profiles_resp.get("data", []):
        rel_bid = prof.get("relationships", {}).get("bundleId", {}).get("data", {}).get("id")
        rel_certs = {
            c.get("id")
            for c in prof.get("relationships", {}).get("certificates", {}).get("data", [])
        }
        if rel_bid == bundle_res_id and cert_res_id in rel_certs:
            chosen_profile = prof
            print(f"Reusing existing active App Store profile: {prof['attributes'].get('name')} ({prof['attributes'].get('uuid')})")
            break

    # 4. Create profile on Apple Developer Portal if missing
    if not chosen_profile:
        profile_name = f"Zad Al-Mumin App Store {cert_serial[-6:]}"
        print(f"Creating new App Store provisioning profile '{profile_name}'...")
        create_resp = api_request(
            token,
            "POST",
            "/profiles",
            body={
                "data": {
                    "type": "profiles",
                    "attributes": {
                        "name": profile_name,
                        "profileType": "IOS_APP_STORE",
                    },
                    "relationships": {
                        "bundleId": {"data": {"type": "bundleIds", "id": bundle_res_id}},
                        "certificates": {"data": [{"type": "certificates", "id": cert_res_id}]},
                    },
                }
            },
        )
        chosen_profile = create_resp["data"]
        print(f"Created App Store profile: {chosen_profile['attributes'].get('name')} ({chosen_profile['attributes'].get('uuid')})")

    # 5. Save .mobileprovision to Xcode Provisioning Profiles directory
    attrs = chosen_profile["attributes"]
    profile_uuid = attrs["uuid"]
    profile_bytes = base64.b64decode(attrs["profileContent"])
    out_dir = Path.home() / "Library" / "MobileDevice" / "Provisioning Profiles"
    out_dir.mkdir(parents=True, exist_ok=True)
    out_path = out_dir / f"{profile_uuid}.mobileprovision"
    out_path.write_bytes(profile_bytes)
    print(f"Installed provisioning profile to: {out_path} ({len(profile_bytes)} bytes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
