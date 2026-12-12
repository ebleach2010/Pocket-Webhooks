#!/bin/bash
# ship.sh WORKTREE OLD NEW PREV_ANCHOR NEW_ANCHOR ENTRYFILE "why"  -> prep with control, real version, hash, commit
set -e
cd "$1"; python3 /root/pa-keep/ship/prep.py "$2" "$3" "$4" "$5" "$6"
node tools/suites/release.mjs 2>&1 | grep -q "^FAIL  R1" && echo "control: R1 FAIL as expected" || { echo "CONTROL DID NOT FAIL"; exit 1; }
python3 -c "
p='worker/index.js'; s=open(p).read(); o=\"\nconst VERSION = '$2';\"; assert s.count(o)==1; open(p,'w').write(s.replace(o,\"\nconst VERSION = '$3';\"))"
node tools/suites/release.mjs 2>&1 | grep -E "checks passed" | tee /tmp/claude-0/ship-release.txt
grep -qE "^([0-9]+)/\1 checks passed" /tmp/claude-0/ship-release.txt || { echo "RELEASE CHECKS NOT ALL GREEN: STOP"; exit 1; }
node tools/staff-v2/hash-client.mjs --write "$7" | tail -1
git add -A && git -c user.name=Claude -c user.email=noreply@anthropic.com commit -q -m "Release $3: $7

Co-Authored-By: Claude <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_018omPHtxY1PqQ5KN4dZifYV" && git log --oneline -1
