#!/usr/bin/env bash
# Locks and unlocks the handover notes.
# The repository only holds the locked copies (handover/locked/*.enc).
# The readable copies live outside the repository, in $NOTES_DIR.
# The key is never stored in any repository. It is read from $NOTES_KEY_FILE.
#
#   bash handover/notes.sh unlock   # locked/*.enc  -> $NOTES_DIR/*
#   bash handover/notes.sh lock     # $NOTES_DIR/*  -> locked/*.enc
#
# Manual recovery for one file, with only openssl:
#   openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 -md sha256 -a -in FILE.enc -out FILE -pass pass:'THE KEY'
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
LOCKED="$HERE/locked"
NOTES_DIR="${NOTES_DIR:-/root/pa-notes}"
NOTES_KEY_FILE="${NOTES_KEY_FILE:-/root/pa-keep/notes.key}"
[ -s "$NOTES_KEY_FILE" ] || { echo "No key at $NOTES_KEY_FILE. Ask Eric for it and save it there (chmod 600)."; exit 1; }
umask 077
case "${1:-}" in
  unlock)
    mkdir -p "$NOTES_DIR"
    for f in "$LOCKED"/*.enc; do
      out="$NOTES_DIR/$(basename "${f%.enc}")"
      openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 -md sha256 -a -in "$f" -out "$out" -pass file:"$NOTES_KEY_FILE"
    done
    echo "Unlocked into $NOTES_DIR";;
  lock)
    mkdir -p "$LOCKED"
    for f in "$NOTES_DIR"/*; do
      [ -f "$f" ] || continue
      enc="$LOCKED/$(basename "$f").enc"
      # Re-lock only when the words changed, so unchanged notes do not churn.
      if [ -f "$enc" ] && openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 -md sha256 -a -in "$enc" -pass file:"$NOTES_KEY_FILE" 2>/dev/null | cmp -s - "$f"; then continue; fi
      openssl enc -aes-256-cbc -pbkdf2 -iter 600000 -md sha256 -salt -a -in "$f" -out "$enc" -pass file:"$NOTES_KEY_FILE"
    done
    echo "Locked into $LOCKED";;
  *) echo "Use: notes.sh lock | unlock"; exit 1;;
esac
