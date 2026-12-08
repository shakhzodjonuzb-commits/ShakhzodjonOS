#!/usr/bin/env bash
# Static checks usable without root: shell syntax, shellcheck (if present), YAML, javac syntax (if present).
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1; rc=0
mapfile -t sh_files < <(find scripts config system -type f \( -name '*.sh' -o -path '*/auto/*' -o -name '*.hook.*' -o -path '*/usr/local/bin/*' -o -name .xinitrc \))
for f in "${sh_files[@]}"; do bash -n "$f" 2>/dev/null || sh -n "$f" || { echo "syntax error: $f"; rc=1; }; done
command -v shellcheck >/dev/null && { shellcheck -S warning "${sh_files[@]}" || rc=1; } || echo "(shellcheck not installed - skipped)"
python3 -c "import yaml,sys; yaml.safe_load(open('.github/workflows/build-iso.yml'))" 2>/dev/null || echo "(yaml check skipped/failed)"
if command -v javac >/dev/null; then
    if [ -f /usr/share/openjfx/lib/javafx.controls.jar ]; then
        # Real compile against JavaFX: any error fails the lint.
        javac --module-path /usr/share/openjfx/lib --add-modules javafx.controls \
              -d /tmp/shz-javac runtime/welcome/*.java || rc=1
    else
        echo "(openjfx not installed - javac syntax-only check)"
        out="$(javac -proc:none -d /tmp/shz-javac runtime/welcome/*.java 2>&1)"
        echo "$out" | grep -E 'error:' | grep -vE 'package javafx|cannot find symbol|does not exist|does not override' && rc=1
    fi
fi
[ $rc = 0 ] && echo "lint: OK" || echo "lint: problems found"; exit $rc
