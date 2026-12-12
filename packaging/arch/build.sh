#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."

# Use Cargo's locked source and a build-local path override, never patch the registry.
manifest=$(cargo metadata --locked --format-version 1 --filter-platform x86_64-unknown-linux-gnu \
    --manifest-path src-tauri/crates/tauritavern/Cargo.toml --features arch-linux |
    jq -er '[.packages[] | select(.name == "tao")] | if length == 1 then .[0].manifest_path else error("expected one Tao dependency") end')
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp -a --reflink=auto "${manifest%/*}" "$work/tao"
patch --batch --forward --fuzz=0 -d "$work/tao" -p1 < packaging/arch/tao-gtk-size.patch

TAURITAVERN_BUILD_BRANCH=main node --run tauri:build -- --bundles deb --features arch-linux -- \
    --locked --config "paths=$(jq -cn --arg path "$work/tao" '[$path]')"
