# يجهّز ملفات القاموس داخل التطبيق:
#   App/Words/base.txt  من src/words.js (الكلمات المختارة)
#   App/Words/freq.txt  من قائمة الكلمات العربية الأكثر استعمالاً (آلاف الكلمات)
import re, sys, os
os.makedirs("App/Words", exist_ok=True)
js = open("src/words.js", encoding="utf-8").read()
base_text = js.split("`")[1]
base = [w.strip() for w in re.split(r"[،,\n]", base_text) if w.strip()]
open("App/Words/base.txt", "w", encoding="utf-8").write("\n".join(base))
seen = set(base)
freq = []
src = sys.argv[1] if len(sys.argv) > 1 else None
if src and os.path.exists(src):
    ok = re.compile(r"[ء-غف-ي]{2,}")
    for line in open(src, encoding="utf-8"):
        parts = line.split()
        if not parts: continue
        w = parts[0]
        if ok.fullmatch(w) and w not in seen:
            seen.add(w); freq.append(w)
open("App/Words/freq.txt", "w", encoding="utf-8").write("\n".join(freq))
print(f"base: {len(base)}  freq: {len(freq)}  total: {len(seen)}")
