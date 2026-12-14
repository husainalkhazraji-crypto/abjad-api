#!/bin/bash
# كل خطوات بناء تطبيق الآيفون هنا، حتى ملف الـ workflow يبقى ثابت.
set -euo pipefail

VERSION="1.0.${RUN_NUMBER:-0}"
IPA="Abjad-v$VERSION.ipa"

echo "== القاموس (آلاف الكلمات)"
curl -fsSL https://raw.githubusercontent.com/hermitdave/FrequencyWords/master/content/2018/ar/ar_50k.txt -o /tmp/ar_50k.txt
python3 tools/make_words.py /tmp/ar_50k.txt

echo "== نص القرآن الكريم (مشروع تنزيل tanzil.net)"
curl -fsSL "https://tanzil.net/pub/download/index.php?quranType=simple-clean&outType=txt-2&agree=true" -o /tmp/quran.txt
head -c 300 /tmp/quran.txt; echo
python3 tools/make_quran.py /tmp/quran.txt

echo "== الأيقونة"
python3 -m venv /tmp/art
/tmp/art/bin/pip install -q pillow
/tmp/art/bin/python tools/make_icon.py

echo "== مشروع Xcode"
brew install xcodegen
sed -i '' "s/MARKETING_VERSION: \"1.0.0\"/MARKETING_VERSION: \"$VERSION\"/; s/CURRENT_PROJECT_VERSION: \"1\"/CURRENT_PROJECT_VERSION: \"${RUN_NUMBER:-1}\"/" project.yml
xcodegen generate

echo "== البناء بدون توقيع"
xcodebuild -project Abjad.xcodeproj -scheme Abjad -configuration Release -sdk iphoneos \
  -destination 'generic/platform=iOS' -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build 2>&1 \
  | grep -E "error:|warning: .*\.swift|BUILD (SUCCEEDED|FAILED)" | grep -v "appintents" | head -80 || true
test -f build/Build/Products/Release-iphoneos/Abjad.app/Abjad || { echo "البناء فشل"; exit 1; }
test -f build/Build/Products/Release-iphoneos/Abjad.app/freq.txt || { echo "القاموس ما انضاف للتطبيق"; exit 1; }
test -f build/Build/Products/Release-iphoneos/Abjad.app/quran.txt || { echo "نص القرآن ما انضاف للتطبيق"; exit 1; }

echo "== تجهيز ملف IPA"
mkdir -p Payload
cp -R build/Build/Products/Release-iphoneos/Abjad.app Payload/
bad=$(cd Payload && find . -print | LC_ALL=C grep '[^ -~]' || true)
if [ -n "$bad" ]; then echo "أسماء ملفات غير إنگليزية داخل التطبيق:"; echo "$bad"; exit 1; fi
ditto -c -k --sequesterRsrc --keepParent Payload "$IPA"
ls -la "$IPA"

if [ -n "${GH_TOKEN:-}" ]; then
  echo "== نشر الإصدار"
  gh release create "v$VERSION" "$IPA" --title "الأبجد $VERSION" \
    --notes "ملف آيفون غير موقّع. وقّعه وثبّته بحساب التوقيع مالتك."
fi
