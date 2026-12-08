#!/usr/bin/env bash
# From Termux: push to GitHub, watch the Actions build, download the ISO.
# Needs: git + gh (pkg install git gh; gh auth login) and a GitHub remote named origin.
set -euo pipefail
cd "$(dirname "$0")/.."
git add -A; git commit -m "${1:-build}" || true
git push origin HEAD
sleep 8
id="$(gh run list --limit 1 --json databaseId -q '.[0].databaseId')"
gh run watch "$id" --exit-status
mkdir -p build/out
gh run download "$id" -n ShakhzodOS-iso -D build/out
ls -lh build/out
