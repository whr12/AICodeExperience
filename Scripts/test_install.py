from pathlib import Path
import sys, os, subprocess, tempfile, tomllib
root=Path(__file__).resolve().parents[1]
for initial in (None, 'model = "example"\r\n', '[sandbox_workspace_write]\nwritable_roots = [\n "D:/other",\n]\n'):
    with tempfile.TemporaryDirectory(prefix="学习 test ") as tmp:
        home=Path(tmp)
        cfg=home/'config.toml'
        agent=home/'AGENTS.md'
        agent.write_bytes(b"Keep me\r\n")
        if initial:
            cfg.write_bytes(initial.encode())
        def run(op,ok=True):
            result=subprocess.run([sys.executable,"-X","utf8",str(root/"Scripts/manage.py"),op],env=dict(os.environ,CODEX_HOME=tmp),capture_output=True)
            assert (result.returncode==0)==ok,result.stderr
        run("Install")
        run("Install")
        run("Update")
        paths=tomllib.loads(cfg.read_text("utf8"))["sandbox_workspace_write"]["writable_roots"]
        assert paths.count(str(root))==1 and agent.read_bytes().startswith(b"Keep me\r\n")
        skill=home/"skills/personal-learning/SKILL.md"
        original=skill.read_bytes()
        skill.write_bytes(b"edited")
        run("Update",False)
        assert skill.read_bytes()==b"edited"
        skill.write_bytes(original)
        run("Uninstall")
        assert not skill.exists() and agent.read_bytes()==b"Keep me\r\n"
        assert (cfg.read_bytes().decode() if cfg.exists() else None)==initial
print("Tests passed")
