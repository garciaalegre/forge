#!/usr/bin/env python3
"""Adds a version to the AltStore/SideStore source (apps.json), replacing it if it already exists.

Also points sourceURL/iconURL at the raw files of the repository the workflow runs in, and refreshes
the app's declared privacy permissions from the built Info.plist so the source never goes stale.
"""

import argparse
import json
import plistlib
import re
import sys


def parse_args():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", required=True, help="Path to apps.json")
    parser.add_argument("--repo", required=True, help="owner/name on GitHub")
    parser.add_argument("--branch", required=True, help="Branch that hosts apps.json")
    parser.add_argument("--bundle-id", required=True)
    parser.add_argument("--version", required=True)
    parser.add_argument("--build", required=True)
    parser.add_argument("--date", required=True, help="ISO 8601 date")
    parser.add_argument("--download-url", required=True)
    parser.add_argument("--size", required=True, type=int, help="Size of the .ipa in bytes")
    parser.add_argument("--min-os", required=True)
    parser.add_argument("--description-file", required=True)
    parser.add_argument("--info-plist", help="Built Info.plist, to list the privacy permissions")
    return parser.parse_args()


def privacy_permissions(info_plist_path):
    with open(info_plist_path, "rb") as file:
        info = plistlib.load(file)
    return {
        key: value
        for key, value in sorted(info.items())
        if key.startswith("NS") and key.endswith("UsageDescription")
    }


def plain_text(markdown):
    """SideStore shows the notes as plain text: drop Markdown heading marks and extra blank lines."""
    lines = [re.sub(r"^#{1,6}\s+", "", line.rstrip()) for line in markdown.strip().splitlines()]
    return re.sub(r"\n{3,}", "\n\n", "\n".join(lines)).strip()


def main():
    args = parse_args()

    with open(args.source, encoding="utf-8") as file:
        source = json.load(file)
    with open(args.description_file, encoding="utf-8") as file:
        description = plain_text(file.read()) or f"Versión {args.version}"

    raw_base = f"https://raw.githubusercontent.com/{args.repo}/{args.branch}"
    source["sourceURL"] = f"{raw_base}/apps.json"
    source["iconURL"] = f"{raw_base}/source/icon.png"

    app = next(
        (item for item in source.get("apps", []) if item.get("bundleIdentifier") == args.bundle_id),
        None,
    )
    if app is None:
        sys.exit(f"error: {args.source} has no app with bundleIdentifier {args.bundle_id}")

    app["iconURL"] = source["iconURL"]
    if args.info_plist:
        permissions = app.setdefault("appPermissions", {})
        permissions.setdefault("entitlements", [])
        permissions["privacy"] = privacy_permissions(args.info_plist)

    entry = {
        "version": args.version,
        "buildVersion": args.build,
        "date": args.date,
        "localizedDescription": description,
        "downloadURL": args.download_url,
        "size": args.size,
        "minOSVersion": args.min_os,
    }
    others = [item for item in app.get("versions", []) if item.get("version") != args.version]
    app["versions"] = [entry] + others

    with open(args.source, "w", encoding="utf-8") as file:
        json.dump(source, file, indent=2, ensure_ascii=False)
        file.write("\n")

    print(f"{args.source}: {args.bundle_id} {args.version} ({args.build}), {len(app['versions'])} version(s)")


if __name__ == "__main__":
    main()
