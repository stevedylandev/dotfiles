#!/bin/bash

DATE=$(date "+%Y-%m-%d %a")
SEPARATOR="────────────────────────────────────────"
FILE=~/everything.txt

if [[ "$(sed -n '17p' "$FILE")" != "$DATE" ]]; then
  { head -n 15 "$FILE"                                    # lines 1-15 stay put (header + blank)
    printf "%s\n%s\n%s\n\n" "$SEPARATOR" "$DATE" "$SEPARATOR"   # new block: lines 16-19
    tail -n +16 "$FILE"                                   # old line 16 onward, pushed down
  } > /tmp/obtf && mv /tmp/obtf "$FILE"
fi

$EDITOR "$FILE"
