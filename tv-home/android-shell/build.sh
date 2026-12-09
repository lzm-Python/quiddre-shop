#!/usr/bin/env bash
# QUIDDRE SHOP 电视端外壳 —— Linux 打包脚本
# 依赖：JDK 17、Android SDK build-tools 34.0.0、platforms;android-34
# 用法：ANDROID_HOME=~/android-sdk ./build.sh
set -e

HERE="$(cd "$(dirname "$0")" && pwd)"
: "${ANDROID_HOME:?请先设置 ANDROID_HOME}"
BT="$ANDROID_HOME/build-tools/34.0.0"
JAR="$ANDROID_HOME/platforms/android-34/android.jar"
OUT="$HERE/build_lin"
WEB="$HERE/../web"

KS="${QUIDDRE_KEYSTORE:-$HOME/.quiddre/quiddre.jks}"
KSPASS="${QUIDDRE_KEYPASS:-quiddre2026}"
ALIAS="${QUIDDRE_KEYALIAS:-quiddre}"

rm -rf "$OUT"
mkdir -p "$OUT/flat" "$OUT/gen" "$OUT/classes" "$OUT/dex" "$OUT/assets"

# 网页资源整份塞进 assets
cp -r "$WEB"/. "$OUT/assets"/

"$BT/aapt2" compile --dir "$HERE/res" -o "$OUT/flat/"

"$BT/aapt2" link -o "$OUT/base.apk" \
  -I "$JAR" \
  --manifest "$HERE/AndroidManifest.xml" \
  -A "$OUT/assets" \
  --java "$OUT/gen" \
  --min-sdk-version 21 --target-sdk-version 25 \
  "$OUT"/flat/*.flat

find "$OUT/gen" -name "*.java" > "$OUT/srcs.txt"
find "$HERE/java" -name "*.java" >> "$OUT/srcs.txt"
javac -nowarn -encoding UTF-8 -source 17 -target 17 -classpath "$JAR" -d "$OUT/classes" @"$OUT/srcs.txt"

"$BT/d8" --release --min-api 21 --lib "$JAR" --output "$OUT/dex" $(find "$OUT/classes" -name "*.class")

cp "$OUT/base.apk" "$OUT/unsigned.apk"
( cd "$OUT/dex" && zip -q ../unsigned.apk classes.dex )
"$BT/zipalign" -f -p 4 "$OUT/unsigned.apk" "$OUT/aligned.apk"

"$BT/apksigner" sign --ks "$KS" --ks-key-alias "$ALIAS" \
  --ks-pass "pass:$KSPASS" --key-pass "pass:$KSPASS" \
  --v1-signing-enabled true --v2-signing-enabled true \
  --out "$OUT/QuiddreShop-1.0.0.apk" "$OUT/aligned.apk"

"$BT/aapt2" dump badging "$OUT/QuiddreShop-1.0.0.apk" | head -6
echo "产物：$OUT/QuiddreShop-1.0.0.apk"