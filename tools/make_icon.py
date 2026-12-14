# أيقونة التطبيق: نجمة ثمانية ذهبية على خلفية بنفسجية غامقة
import math
from PIL import Image, ImageDraw
S = 1024
img = Image.new("RGB", (S, S), (22, 18, 42))
d = ImageDraw.Draw(img)
gold, dark = (231, 189, 85), (22, 18, 42)
c = S / 2
def square(r, rot):
    return [(c + r * math.cos(math.radians(rot + 45 + 90 * i)), c + r * math.sin(math.radians(rot + 45 + 90 * i))) for i in range(4)]
for r, col in ((400, gold), (330, dark), (290, gold)):
    d.polygon(square(r, 0), fill=col)
    d.polygon(square(r, 45), fill=col)
d.ellipse((c - 150, c - 150, c + 150, c + 150), fill=dark)
d.ellipse((c - 110, c - 110, c + 110, c + 110), outline=gold, width=26)
img.save("App/Assets.xcassets/AppIcon.appiconset/icon.png")
