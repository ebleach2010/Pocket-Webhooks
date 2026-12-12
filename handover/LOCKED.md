# Handover notes are locked

The notes are in `locked/` and need Eric's key to read.
Ask Eric for the key, save it to `/root/pa-keep/notes.key` (chmod 600), then run `bash handover/notes.sh unlock`.
Edit the readable copies in `/root/pa-notes/`, then run `bash handover/notes.sh lock` and commit `locked/`.
Never commit the key or the readable copies.
