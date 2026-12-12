#!/usr/bin/env python3
# prep.py OLD NEW PREV_ANCHOR NEW_ANCHOR ENTRYFILE  (run inside the worktree)
# Rebuilt 2026-12-02 from release 11.91's commit (883b2bee). Leaves worker/index.js VERSION at OLD so ship.sh can
# run release.mjs as a control (R1 must FAIL) before it bumps VERSION.
import re, sys

js_esc = lambda t: re.sub(r'([^A-Za-z0-9_])', r'\\\1', t)

old, new, prev_anchor, new_anchor, entry_file = sys.argv[1:6]
key = lambda v: v.split('.')[0] + v.split('.')[1].rjust(2, '0')
ko, kn = key(old), key(new)
eo, en = old.replace('.', r'\.'), new.replace('.', r'\.')


def sub_once(path, a, b):
    s = open(path).read()
    assert s.count(a) == 1, (path, a, s.count(a))
    open(path, 'w').write(s.replace(a, b))


entry = open(entry_file).read().rstrip('\n') + '\n'
assert f"version: '{new}'," in entry and new_anchor in entry
sub_once('worker/devnotes.js', 'export const DEV_NOTES = [\n', 'export const DEV_NOTES = [\n' + entry)
sub_once('public/js/changelog.js', f"export const VERSION = '{old}';", f"export const VERSION = '{new}';")
sub_once('public/js/version.js', f"export const VERSION = '{old}';", f"export const VERSION = '{new}';")
w = open('worker/index.js').read()
tag = re.search(r"const BUILD_TAG = 'v(\d{4}-\d{2}-\d{2})-release" + ko + "';", w)
assert tag, 'BUILD_TAG'
sub_once('worker/index.js', tag.group(0), tag.group(0).replace('release' + ko, 'release' + kn))

p = 'tools/suites/release.mjs'
s = open(p).read()
pre = f"  const entry{ko} = (DEVSRC.match(/"
i = s.find(pre)
assert i >= 0 and s.count(pre) == 1, 'entry line for ' + old
j = s.index('\n', i) + 1
assert js_esc(prev_anchor) in s[i:j], ('anchor not in entry line', s[i:j])
m = type('M', (), {'end': lambda self: j})()
today = __import__('datetime').date.today().isoformat()
line = (f"  // RE-PINNED {today} (v{new}): release{kn}.\n"
        f"  // NEGATIVE CONTROL (run {today}, v{new}): the worker's VERSION left at '{old}' made R1 read FAIL.\n"
        f"  const entry{kn} = (DEVSRC.match(/\\{{\\n\\s+\\/\\/ {js_esc(new_anchor)}[\\s\\S]*?\\n  \\}},/) || [''])[0];\n")
s = s[:m.end()] + line + s[m.end():]
s = s.replace(f"check('R1 both versions read {old} with the new tag, the {old} to 7.21",
              f"check('R1 both versions read {new} with the new tag, the {new} to 7.21", 1)
s = s.replace(f"/export const VERSION = '{eo}';/.test(CL) && /const VERSION = '{eo}';/.test(W) && /const BUILD_TAG = 'v{tag.group(1)}-release{ko}';/.test(W)",
              f"/export const VERSION = '{en}';/.test(CL) && /const VERSION = '{en}';/.test(W) && /const BUILD_TAG = 'v{tag.group(1)}-release{kn}';/.test(W)", 1)
s = s.replace(f"&& dev.DEV_NOTES[0]?.version === '{old}'\n", f"&& dev.DEV_NOTES[0]?.version === '{new}'\n", 1)
olds = f"    && /version: '{eo}',\\n\\s+quiet: true,\\n\\s+client: \\[\\],\\n\\s+admin: \\[/.test(entry{ko})"
assert s.count(olds) == 1, 'old R1 entry line'
news = f"    && /version: '{en}',\\n\\s+quiet: true,\\n\\s+client: \\[\\],\\n\\s+admin: \\[/.test(entry{kn}) && !DASH.test(entry{kn}) && !HARD.some((re) => re.test(entry{kn}))\n"
s = s.replace(olds, news + olds, 1)
assert f"read {new} with the new tag" in s and f"version === '{new}'" in s and f"release{kn}';/.test(W)" in s
open(p, 'w').write(s)
print('prepped', new)
