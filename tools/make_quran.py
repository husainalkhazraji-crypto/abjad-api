# يجهّز نص القرآن الكريم داخل التطبيق: App/Words/quran.txt بصيغة  سورة|آية|النص
# المصدر: مشروع تنزيل (Tanzil Project) — https://tanzil.net — النسخة الإملائية المبسّطة بدون تشكيل
import sys, os
src = sys.argv[1]
os.makedirs("App/Words", exist_ok=True)
rows = []
for line in open(src, encoding="utf-8-sig"):
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    parts = line.split("|", 2)
    if len(parts) != 3 or not parts[0].isdigit() or not parts[1].isdigit():
        continue
    rows.append(f"{int(parts[0])}|{int(parts[1])}|{parts[2].strip()}")
if len(rows) != 6236:
    sys.exit(f"نص القرآن ناقص: {len(rows)} آية بدل 6236")
open("App/Words/quran.txt", "w", encoding="utf-8").write("\n".join(rows))
print(f"quran: {len(rows)} ayat")
