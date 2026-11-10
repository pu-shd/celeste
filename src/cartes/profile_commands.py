"""Clean-image profile evidence using only macOS base utilities."""

from __future__ import annotations

import json
from typing import Any

from cartes.errors import IntegrityError

SNAPSHOT_COMMAND = r"""
# profile-snapshot-v1
set -euo pipefail
root=$1
[ -d "$root" ] && [ ! -L "$root" ]
printf 'PROFILE_SNAPSHOT_V1\0'
/usr/bin/find -s "$root" -exec /bin/bash -c '
set -euo pipefail
root=$1
shift
for path do
    [ ! -L "$path" ] || exit 1
    if [ "$path" = "$root" ]; then name=.; else name=${path#"$root"/}; fi
    mode=$(/usr/bin/stat -f %Lp "$path")
    if [ -d "$path" ]; then
        printf "%s\0directory\0%s\0%s\0-\0" "$name" "$mode" 0
    elif [ -f "$path" ]; then
        size=$(/usr/bin/stat -f %z "$path")
        line=$(/usr/bin/shasum -a 256 -- "$path")
        digest=${line%% *}
        [ "${#digest}" -eq 64 ] || exit 1
        case "$digest" in *[!0-9a-f]*) exit 1 ;; esac
        printf "%s\0file\0%s\0%s\0%s\0" "$name" "$mode" "$size" "$digest"
    else
        exit 1
    fi
done
' sh "$root" {} +
printf 'END\0'
"""

DECISION_COMMAND = r"""
# profile-decision-v1
set -euo pipefail
root=$1
decision=$2
expected_hash=$3
[ -d "$root" ] && [ ! -L "$root" ]
marker=$root/profile-import.ini
[ -f "$marker" ] && [ ! -L "$marker" ]
/usr/bin/awk -v wanted="$decision" '
BEGIN { headers=0; schemas=0; decisions=0; bad=0 }
{ sub(/\r$/, ""); if ($0=="") next
  if ($0=="[profile-import]") { headers++; next }
  if ($0=="schema-version=1") { schemas++; next }
  if ($0=="decision=" wanted) { decisions++; next }
  bad=1
}
END { exit(headers!=1 || schemas!=1 || decisions!=1 || bad) }
' "$marker"
case "$decision" in
  declined)
    for path in "$root"/* "$root"/.[!.]* "$root"/..?*; do
        [ -e "$path" ] || [ -L "$path" ] || continue
        [ "$path" = "$marker" ] || exit 1
    done
    ;;
  imported)
    [ -d "$root/database" ] && [ ! -L "$root/database" ]
    [ -d "$root/catalog" ] && [ ! -L "$root/catalog" ]
    database=$root/database/cdc.db
    catalog=$root/catalog/owner-import-fixture.txt
    [ -s "$database" ] && [ ! -L "$database" ]
    [ -f "$catalog" ] && [ ! -L "$catalog" ]
    actual=$(/usr/bin/shasum -a 256 -- "$database")
    [ "${actual%% *}" = "$expected_hash" ]
    [ "$(/usr/bin/wc -c < "$catalog" | /usr/bin/tr -d " ")" -eq 26 ]
    [ "$(/bin/cat "$catalog")" = profile-import-fixture-v1 ]
    [ ! -e "$root/skychart.ini" ] && [ ! -L "$root/skychart.ini" ]
    ;;
  *) exit 1 ;;
esac
printf '{"schema_version":1,"result":"pass","decision":"%s"}\n' "$decision"
"""


def parse_snapshot_transport(text: str) -> dict[str, Any]:
    from cartes.profile_native import parse_snapshot

    if len(text) > 64 * 1024 * 1024:
        raise IntegrityError("native profile snapshot exceeds its transport bound")
    tokens = text.split("\0")
    if (
        len(tokens) < 8
        or tokens[0] != "PROFILE_SNAPSHOT_V1"
        or tokens[-2:] != ["END", ""]
        or (len(tokens) - 3) % 5
    ):
        raise IntegrityError("unparsed native profile snapshot transport")
    rows = []
    try:
        for index in range(1, len(tokens) - 2, 5):
            name, kind, mode, size, digest = tokens[index : index + 5]
            if (
                not mode
                or any(c not in "01234567" for c in mode)
                or not size.isascii()
                or not size.isdecimal()
            ):
                raise ValueError("invalid mode or size")
            rows.append(
                {
                    "path": name,
                    "kind": kind,
                    "mode": int(mode, 8),
                    "size": int(size),
                    "sha256": None if digest == "-" else digest,
                }
            )
    except (ValueError, OverflowError) as error:
        raise IntegrityError("unparsed native profile snapshot fields") from error
    return parse_snapshot(json.dumps({"schema_version": 1, "result": "pass", "entries": rows}))
