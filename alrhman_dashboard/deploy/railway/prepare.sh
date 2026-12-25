#!/bin/bash
# يبني نسخة الويب على macOS وينسخها إلى deploy/railway/site جاهزة للرفع (مقابل prepare.ps1).
#   bash deploy/railway/prepare.sh          يعرض ما سيُحذف ويسأل قبل الاستبدال
#   bash deploy/railway/prepare.sh --yes    بلا سؤال
# لا يرفع ولا ينشر شيئاً. النشر يبدأ عند دفع site/ إلى GitHub.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../.." && pwd)"
site="$here/site"
build="$root/build/web"
cd "$root"

flutter build web --dart-define=API_BASE_URL= --no-wasm-dry-run

# عنوان فارغ = نفس نطاق اللوحة، وnginx يمرّر /api. أي عنوان مكتوب داخل البناء خطأ.
[ -s "$build/main.dart.js" ] && [ -s "$build/index.html" ] || {
  echo "توقف: البناء ناقص. لم يتغير site/." >&2; exit 1; }
if grep -oE '[A-Za-z0-9.-]*railway\.app|localhost:[0-9]+' "$build/main.dart.js" | sort -u | grep .; then
  echo "توقف: البناء يحتوي العنوان أعلاه بدل نفس النطاق. لم يتغير site/." >&2; exit 1
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
list() { (cd "$1" && find . -type f ! -path './downloads/*' ! -name .DS_Store | LC_ALL=C sort); }
mkdir -p "$site"
list "$site" > "$work/old"
list "$build" > "$work/new"
LC_ALL=C comm -23 "$work/old" "$work/new" > "$work/extra"

# صفحة منشورة لا ينتجها البناء (سياسة الخصوصية مثلاً) تبقى: لو حُذفت لعرض nginx
# اللوحة مكانها برمز 200 دون أي خطأ ظاهر.
published='\.(html?|pdf|txt|xml)$|^\./\.well-known/'
grep -E "$published" "$work/extra" > "$work/keep" || true
grep -vE "$published" "$work/extra" > "$work/remove" || true

echo
echo "== في site/ ولا ينتجها البناء، وستبقى (إضافة إلى downloads/):"
sed 's/^/   /' "$work/keep"; [ -s "$work/keep" ] || echo "   لا شيء"
echo "== في site/ ولا ينتجها البناء، وستُحذف:"
sed 's/^/   /' "$work/remove"; [ -s "$work/remove" ] || echo "   لا شيء"
[ -f "$build/privacy.html" ] || grep -qx './privacy.html' "$work/keep" || {
  echo "توقف: صفحة الخصوصية privacy.html غير موجودة. لم يتغير site/." >&2; exit 1; }

if [ "${1:-}" != "--yes" ]; then
  printf 'استبدال محتوى site/؟ اكتب y للمتابعة: '
  read -r answer || answer=''
  [ "$answer" = "y" ] || { echo "أُلغي. لم يتغير site/."; exit 1; }
fi

mkdir "$work/kept"
while IFS= read -r f; do
  mkdir -p "$work/kept/$(dirname "$f")"
  cp -p "$site/$f" "$work/kept/$f"
done < "$work/keep"
find "$site" -mindepth 1 -maxdepth 1 ! -name downloads -exec rm -rf {} +
cp -R "$build/." "$site/"
rm -f "$site/.last_build_id"
cp -R "$work/kept/." "$site/"

echo "جاهز: deploy/railway/site (لم يُنشر شيء)"
