#!/usr/bin/env bash
# Meu Calebe – gera o APK da demonstração e publica para download em Releases.
# Quem roda este arquivo é o GitHub (.github/workflows/apk.yml), a cada envio.
# Os arquivos ficam todos na raiz do repositório; aqui eles são montados no
# formato de projeto Android antes de compilar.
set -euo pipefail
cd "$(dirname "$0")"

faltam=""
for f in index.html icone.png MainActivity.java AndroidManifest.xml app.gradle; do
  [ -f "$f" ] || faltam="$faltam $f"
done
if [ -n "$faltam" ]; then
  echo "::error::Faltam arquivos no repositório:$faltam"
  exit 1
fi

# 1) Montar o projeto Android
P="$PWD/_projeto"
M="$P/app/src/main"
rm -rf "$P"
mkdir -p "$M/java/app/meucalebe/demo" "$M/assets" "$M/res/values" "$M/res/mipmap-anydpi-v26" "$M/res/drawable-nodpi"
cp index.html "$M/assets/index.html"
cp icone.png "$M/res/drawable-nodpi/ic_launcher_foreground.png"
cp MainActivity.java "$M/java/app/meucalebe/demo/MainActivity.java"
cp AndroidManifest.xml "$M/AndroidManifest.xml"
cp app.gradle "$P/app/build.gradle"

cat > "$P/settings.gradle" <<'FIM'
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}
rootProject.name = 'MeuCalebe'
include ':app'
FIM

cat > "$P/build.gradle" <<'FIM'
plugins {
    id 'com.android.application' version '8.5.2' apply false
}
FIM

cat > "$P/gradle.properties" <<'FIM'
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.nonTransitiveRClass=true
FIM

cat > "$M/res/values/strings.xml" <<'FIM'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">Meu Calebe</string>
</resources>
FIM

cat > "$M/res/values/colors.xml" <<'FIM'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="icone_fundo">#FFFFFF</color>
</resources>
FIM

cat > "$M/res/mipmap-anydpi-v26/ic_launcher.xml" <<'FIM'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/icone_fundo" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
FIM

# 2) Chave de assinatura: criada uma vez e guardada no cache do GitHub, nunca no código
CH="$HOME/.mc-chave"
mkdir -p "$CH"
if [ ! -f "$CH/demo.keystore" ]; then
  keytool -genkeypair -keystore "$CH/demo.keystore" -alias meucalebe -keyalg RSA -keysize 2048 \
    -validity 10000 -storepass meucalebe -keypass meucalebe -dname "CN=Meu Calebe Demonstracao, C=BR"
fi
export MC_CHAVE="$CH/demo.keystore"

# 3) Compilar
(cd "$P" && gradle --no-daemon assembleRelease)
cp "$P/app/build/outputs/apk/release/app-release.apk" MeuCalebe.apk

# 4) Conferir a assinatura e montar as notas da versão
BT=$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -n 1)
"$BT/apksigner" verify MeuCalebe.apk
{
  echo "Aplicativo de demonstração do Meu Calebe para Android. Dados fictícios, salvos só no celular."
  echo
  echo "Conferência automática:"
  echo '```'
  "$BT/aapt" dump badging MeuCalebe.apk | grep -E "^(package|sdkVersion|targetSdkVersion|application-label):" || true
  "$BT/apksigner" verify --print-certs MeuCalebe.apk | grep -E "Signer #1 certificate (DN|SHA-256)" || true
  echo "Tamanho: $(stat -c %s MeuCalebe.apk) bytes"
  echo '```'
} > notas.md
cat notas.md

# 5) Publicar (o link .../releases/latest/download/MeuCalebe.apk sempre baixa a versão mais recente)
if [ -n "${GH_TOKEN:-}" ]; then
  [ -z "${GITHUB_REPOSITORY:-}" ] || export GH_REPO="$GITHUB_REPOSITORY"
  TAG="v1.0.${GITHUB_RUN_NUMBER:-1}"
  [ "${GITHUB_RUN_ATTEMPT:-1}" = "1" ] || TAG="$TAG-${GITHUB_RUN_ATTEMPT}"
  gh release create "$TAG" MeuCalebe.apk --title "Meu Calebe (demonstração) $TAG" --notes-file notas.md --latest
fi
