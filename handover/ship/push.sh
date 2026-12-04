#!/bin/bash
# push.sh <worktree> <branch>: push HEAD to origin/<branch> with retries; prints PUSH_OK or PUSH_FAILED truthfully.
cd "$1" || exit 2
for i in 1 2 3 4 5; do
  if git -c push.negotiate=true push -q origin HEAD:"$2" 2>/tmp/pa-push.err; then echo "PUSH_OK $2"; exit 0; fi
  grep -iv "moved\|location\|negotiation" /tmp/pa-push.err | head -2; sleep $((2**i))
done
echo "PUSH_FAILED $2"; exit 1
