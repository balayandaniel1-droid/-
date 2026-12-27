#!/usr/bin/env bash
# Types against the real Roblox API + project build. Needs rojo and luau-lsp in PATH
# and Roblox definitions: https://github.com/JohnnyMorganz/luau-lsp (scripts/globalTypes.d.luau)
set -e
cd "$(dirname "$0")/.."
DEFS="${ROBLOX_DEFS:-globalTypes.d.luau}"
mkdir -p build src/client
rojo sourcemap default.project.json -o build/sourcemap.json
luau-lsp analyze --definitions="@roblox=$DEFS" --sourcemap=build/sourcemap.json --base-luaurc=.luaurc \
  --ignore="src/shared/MeshData/**" src
rojo build default.project.json -o build/RocketEscape.rbxl
echo "types and build: OK"
