"""Baut auth.js in gym.html ein und setzt eine neue Versionsnummer (version.json).
Nach JEDER Änderung an gym.html oder entwicklung/auth.js vor dem Push ausführen: python3 entwicklung/build.py"""
import datetime, json, pathlib, re
ROOT = pathlib.Path(__file__).resolve().parents[1]
MARK = "/* Anmeldung, Profil und Bereiche"
version = datetime.datetime.now().strftime("%Y-%m-%d-%H%M%S")
auth = (ROOT / "entwicklung" / "auth.js").read_text(encoding="utf-8")
auth = re.sub(r'const APP_VERSION="[^"]*"', f'const APP_VERSION="{version}"', auth).rstrip("\n") + "\n"
(ROOT / "entwicklung" / "auth.js").write_text(auth, encoding="utf-8")
for name in ["gym"]:
    f = ROOT / f"{name}.html"; s = f.read_text(encoding="utf-8")
    i = s.find(MARK); assert i > 0 and s.count(MARK) == 1, f"{name}: auth.js-Block nicht eindeutig gefunden"
    j = s.find("</script>", i)
    f.write_text(s[:i] + auth + s[j:], encoding="utf-8"); print("✓", f.name)
(ROOT / "version.json").write_text(json.dumps({"v": version}), encoding="utf-8")
print("Version", version)
