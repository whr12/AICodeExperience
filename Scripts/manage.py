"""Manage only the user's personal-learning configuration."""
import json, os, re, sys, tomllib
from pathlib import Path
from tempfile import NamedTemporaryFile

repo = Path(__file__).resolve().parents[1]
home = Path(os.environ.get("CODEX_HOME") or Path.home()/".codex").resolve()
action = sys.argv[1]
if action not in ("Install", "Update", "Uninstall"):
    sys.exit("Unknown action")
remove = action == "Uninstall"
state = home/"personal-learning.json"
agent = home/"AGENTS.md"
skill = home/"skills/personal-learning/SKILL.md"
cfg = home/"config.toml"
start, end = "<!-- AICodeExperience begin -->", "<!-- AICodeExperience end -->"

def read(p):
    return p.read_bytes().decode("utf8") if p.exists() else None

def check(ok, msg):
    if not ok:
        sys.exit(msg)

def write(p, s):
    if s is None:
        p.unlink(missing_ok=True)
        return
    p.parent.mkdir(parents=True, exist_ok=True)
    with NamedTemporaryFile(dir=p.parent, delete=False) as f:
        f.write(s.encode("utf8"))
    os.replace(f.name, p)

def template(path):
    return (repo/"Codex"/path.relative_to(home)).read_text("utf8").replace(
        "{{HOME}}", home.as_posix()).replace("{{REPO}}", repo.as_posix())

def parse(s):
    return tomllib.loads((s or "").removeprefix("\ufeff"))

def grant(s):
    table = "sandbox_workspace_write"
    data = parse(s)
    roots = data.get(table, {}).get("writable_roots", [])
    if any(Path(x) == repo for x in roots):
        return s, ""
    text = s or ""
    value = json.dumps(str(repo), ensure_ascii=False)
    header = re.search(r"(?m)^\[sandbox_workspace_write\][ \t]*(?:#.*)?\r?$", text)
    if table not in data:
        pos = len(text)
        text += "\n[sandbox_workspace_write]\nwritable_roots = [" + value + "]\n"
    else:
        check(header, "Unsupported sandbox table syntax")
        pos = header.end()
        if "writable_roots" in data[table]:
            match = re.search(r"(?m)^[ \t]*writable_roots\s*=\s*\[", text[pos:])
            check(match, "Unsupported writable_roots syntax")
            pos += match.end()
            text = text[:pos] + value + ", " + text[pos:]
        else:
            text = text[:pos] + "\nwritable_roots = [" + value + "]" + text[pos:]
    data.setdefault(table, {})["writable_roots"] = [str(repo)] + roots
    check(parse(text) == data, "Unexpected TOML change")
    return text, text[pos:pos+len(text)-len(s or "")]

old = {p: read(p) for p in (agent, skill, cfg, state)}
a, k, t, meta = old.values()
if not meta and remove:
    sys.exit(0)
if not remove:
    check((repo/"INDEX.md").is_file(), "Missing INDEX.md")
    check(not (read(home/"AGENTS.override.md") or "").strip(), "AGENTS.override.md takes priority")
info = json.loads(meta) if meta else {}
base = a
original = t
if meta:
    check(Path(info["repo"]) == repo, "Uninstall the other checkout first")
    check(k == info["skill"], "Local skill edited; reconcile before continuing")
    check((a or "").count(info["block"]) == 1, "Managed instruction block changed")
    base = a.replace(info["block"], "", 1) or ("" if info["existing"] else None)
    delta = info["added"]
    if delta:
        check(t and t.count(delta)==1, "Permission entry edited; review config.toml")
        original = t.replace(delta, "", 1) or ("" if info["had_config"] else None)
        check(grant(original)[0] == t, "Cannot safely reverse permission edit")
else:
    check(k is None and start not in (a or ""), "Existing unmanaged skill or instructions")
if remove:
    new = {agent:base, skill:None, cfg:original, state:None}
else:
    block = ("\n\n" if base else "") + start + "\n" + template(agent).strip() + "\n" + end + "\n"
    target = template(skill)
    updated, delta = grant(original)
    record = dict(repo=str(repo), existing=base is not None, block=block, skill=target, added=delta, had_config=original is not None)
    new = {agent:(base or "")+block, skill:target, cfg:updated,
           state:json.dumps(record, ensure_ascii=False, indent=2)}
done = []
try:
    for path, content in new.items():
        if old[path] != content:
            check(read(path) == old[path], "Concurrent edit")
            write(path, content)
            done.append(path)
        check(read(path) == content, "Verification failed")
except BaseException:
    for path in reversed(done):
        write(path, old[path])
    raise
print(action, "OK", home)
