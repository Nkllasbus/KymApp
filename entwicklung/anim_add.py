"""Neue Übungs-Animation einbauen: GIF umwandeln, in ANIM eintragen, GA_V hochzählen, Liste abhaken.
Aufruf: python3 entwicklung/anim_add.py <gif> <img> [--flip]"""
import sys, re, shutil, subprocess, datetime
gif, img = sys.argv[1], sys.argv[2]; flip = ["--flip"] if "--flip" in sys.argv else []
orig = f"entwicklung/gemini/{img}_v2.gif"; shutil.copy(gif, orig)
subprocess.run([sys.executable, "entwicklung/gif2webp.py", orig, f"gym-anim/{img}.webp", "150", *flip], check=True)
s = open("gym.html").read()
m = re.search(r'ANIM=new Set\(\[([^\]]*)\]\)', s); items = re.findall(r'"([^"]+)"', m.group(1))
if img not in items: items.append(img); s = s.replace(m.group(0), "ANIM=new Set([" + ",".join(f'"{x}"' for x in items) + "])")
v = int(re.search(r'GA_V="(\d+)"', s).group(1)); s = re.sub(r'GA_V="\d+"', f'GA_V="{v+1}"', s, count=1)
open("gym.html", "w").write(s)
md = open("entwicklung/animationen.md").read(); day = datetime.date.today().strftime("%d.%m.%Y")
md = re.sub(rf'(\| \d+ \| {re.escape(img)} \| [^|]+\| )[^|]+(\|)', rf'\g<1>fertig ({day}{", gespiegelt" if flip else ""}) \2', md, count=1)
open("entwicklung/animationen.md", "w").write(md)
c = open("CLAUDE.md").read(); c = re.sub(r'Aktuell `GA_V="\d+"`', f'Aktuell `GA_V="{v+1}"`', c); open("CLAUDE.md", "w").write(c)
print("eingebaut:", img, "GA_V", v + 1)
