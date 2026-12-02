#!/usr/bin/env bash
# Meu Calebe – gera o APK e publica para download em Releases.
# Quem roda este arquivo é o GitHub (.github/workflows/apk.yml), a cada envio.
#
# Com o arquivo endereco.txt (endereço do sistema no servidor, começando com https://),
# o app abre o sistema de verdade (PHP + MySQL), em tela cheia, pelo Chrome do celular.
# Sem ele, o app é a demonstração com dados fictícios (index.html dentro do app).
set -euo pipefail
cd "$(dirname "$0")"

SITE=""
if [ -f endereco.txt ]; then
  SITE=$(tr -d '\r' < endereco.txt | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' | sed -n '/./{p;q;}')
fi
if [ -n "$SITE" ]; then MODO=site; else MODO=demo; fi
echo "Modo: $MODO"

precisa="icone.png app.gradle"
[ "$MODO" = demo ] && precisa="$precisa index.html MainActivity.java AndroidManifest.xml"
faltam=""
for f in $precisa; do [ -f "$f" ] || faltam="$faltam $f"; done
if [ -n "$faltam" ]; then
  echo "::error::Faltam arquivos no repositório:$faltam"
  exit 1
fi

if [ "$MODO" = site ]; then
  SITE="${SITE%%#*}"; SITE="${SITE%%\?*}"
  if ! printf '%s' "$SITE" | grep -Eq '^https://[A-Za-z0-9.-]+(:[0-9]+)?(/[^[:space:]"<>]*)?$'; then
    echo "::error::O endereço em endereco.txt precisa começar com https:// (exemplo: https://meucalebe.seudominio.com.br/). Está assim: $SITE"
    exit 1
  fi
  ORIGEM=$(printf '%s' "$SITE" | sed -E 's#^(https://[^/]+).*#\1#' | tr 'A-Z' 'a-z')
  CAMINHO=$(printf '%s' "$SITE" | sed -E 's#^https://[^/]+##')
  [ -n "$CAMINHO" ] || CAMINHO=/
  case "$CAMINHO" in */|*.html|*.htm|*.php) ;; *) CAMINHO="$CAMINHO/" ;; esac
  INICIO="$ORIGEM${CAMINHO}?app=android"
  PACOTE=app.meucalebe
  echo "O app vai abrir: $INICIO"
else
  PACOTE=app.meucalebe.demo
fi

# 1) Chave de assinatura (fica fora do código)
CH=$(mktemp -d)
if [ "$MODO" = site ]; then
  # App de verdade: chave fixa, guardada no segredo MC_CHAVE do GitHub (formato senha:base64)
  if [ -z "${MC_CHAVE:-}" ]; then
    echo "::warning::Falta a chave do app (segredo MC_CHAVE). Cadastre em Settings → Secrets and variables → Actions e confira se o .github/workflows/apk.yml passa o MC_CHAVE. Nada foi publicado."
    exit 0
  fi
  segredo=$(printf '%s' "$MC_CHAVE" | tr -d '[:space:]')
  senha=${segredo%%:*}
  if [ "$senha" = "$segredo" ] || [ -z "$senha" ]; then
    echo "::error::O segredo MC_CHAVE está num formato inesperado. Cole de novo o conteúdo inteiro do arquivo da chave."
    exit 1
  fi
  if ! printf '%s' "${segredo#*:}" | base64 -d > "$CH/app.p12" 2>/dev/null \
     || ! keytool -list -keystore "$CH/app.p12" -storepass "$senha" -alias meucalebe >/dev/null 2>&1; then
    echo "::error::Não foi possível abrir a chave do segredo MC_CHAVE. Cole de novo o conteúdo inteiro do arquivo da chave."
    exit 1
  fi
  export MC_CHAVE_ARQUIVO="$CH/app.p12" MC_CHAVE_SENHA="$senha"
else
  # Demonstração: chave criada uma vez e guardada no cache do GitHub
  C="$HOME/.mc-chave"
  mkdir -p "$C"
  if [ ! -f "$C/demo.keystore" ]; then
    keytool -genkeypair -keystore "$C/demo.keystore" -alias meucalebe -keyalg RSA -keysize 2048 \
      -validity 10000 -storepass meucalebe -keypass meucalebe -dname "CN=Meu Calebe Demonstracao, C=BR"
  fi
  export MC_CHAVE_ARQUIVO="$C/demo.keystore" MC_CHAVE_SENHA=meucalebe
fi
unset MC_CHAVE
[ "$MODO" = site ] && export MC_SITE=1 || export MC_SITE=0

# 2) Montar o projeto Android
P="$PWD/_projeto"
M="$P/app/src/main"
rm -rf "$P"
mkdir -p "$M/res/values" "$M/res/mipmap-anydpi-v26" "$M/res/drawable-nodpi"
cp icone.png "$M/res/drawable-nodpi/ic_launcher_foreground.png"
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
android.useAndroidX=true
android.nonTransitiveRClass=true
FIM

cat > "$M/res/values/colors.xml" <<'FIM'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="icone_fundo">#FFFFFF</color>
    <color name="barra">#F6F8F7</color>
    <color name="barra_nav">#FFFFFF</color>
</resources>
FIM

cat > "$M/res/mipmap-anydpi-v26/ic_launcher.xml" <<'FIM'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/icone_fundo" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
FIM

if [ "$MODO" = site ]; then
  INICIO_XML=$(printf '%s' "$INICIO" | sed -e 's/&/\&amp;/g')
  cat > "$M/AndroidManifest.xml" <<FIM
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <application
        android:allowBackup="true"
        android:icon="@mipmap/ic_launcher"
        android:roundIcon="@mipmap/ic_launcher"
        android:label="@string/app_name"
        android:supportsRtl="true"
        android:theme="@android:style/Theme.Translucent.NoTitleBar">

        <meta-data
            android:name="asset_statements"
            android:resource="@string/asset_statements" />

        <activity
            android:name="com.google.androidbrowserhelper.trusted.LauncherActivity"
            android:alwaysRetainTaskState="true"
            android:exported="true"
            android:label="@string/app_name">
            <meta-data
                android:name="android.support.customtabs.trusted.DEFAULT_URL"
                android:value="$INICIO_XML" />
            <meta-data
                android:name="android.support.customtabs.trusted.STATUS_BAR_COLOR"
                android:resource="@color/barra" />
            <meta-data
                android:name="android.support.customtabs.trusted.NAVIGATION_BAR_COLOR"
                android:resource="@color/barra_nav" />
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
FIM
  cat > "$M/res/values/strings.xml" <<FIM
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">Meu Calebe</string>
    <string name="asset_statements" translatable="false">[{\"relation\": [\"delegate_permission/common.handle_all_urls\"], \"target\": {\"namespace\": \"web\", \"site\": \"$ORIGEM\"}}]</string>
</resources>
FIM
else
  mkdir -p "$M/java/app/meucalebe/demo" "$M/assets"
  cp index.html "$M/assets/index.html"
  cp MainActivity.java "$M/java/app/meucalebe/demo/MainActivity.java"
  cp AndroidManifest.xml "$M/AndroidManifest.xml"
  cat > "$M/res/values/strings.xml" <<'FIM'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">Meu Calebe</string>
</resources>
FIM
fi

# 3) Compilar
(cd "$P" && gradle --no-daemon assembleRelease)
cp "$P/app/build/outputs/apk/release/app-release.apk" MeuCalebe.apk

# 4) Conferir a assinatura e montar as notas da versão
BT=$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -n 1)
"$BT/apksigner" verify MeuCalebe.apk
FP=$(keytool -list -v -keystore "$MC_CHAVE_ARQUIVO" -storepass "$MC_CHAVE_SENHA" -alias meucalebe 2>/dev/null | sed -n 's/^[[:space:]]*SHA256: //p')
cat > assetlinks.json <<FIM
[
  {
    "relation": ["delegate_permission/common.handle_all_urls"],
    "target": {
      "namespace": "android_app",
      "package_name": "$PACOTE",
      "sha256_cert_fingerprints": ["$FP"]
    }
  }
]
FIM
{
  if [ "$MODO" = site ]; then
    echo "Aplicativo Meu Calebe para Android. Abre o sistema em $ORIGEM (mesma conta e mesmos dados do site)."
    echo
    echo "No servidor, o arquivo public_html/.well-known/assetlinks.json precisa ter a impressão digital abaixo (o arquivo assetlinks.json desta versão já vem pronto)."
  else
    echo "Aplicativo de demonstração do Meu Calebe para Android. Dados fictícios, salvos só no celular."
  fi
  echo
  echo "Conferência automática:"
  echo '```'
  "$BT/aapt" dump badging MeuCalebe.apk | grep -E "^(package|sdkVersion|targetSdkVersion|application-label):" || true
  echo "Impressão digital da chave (SHA-256): $FP"
  "$BT/apksigner" verify --print-certs MeuCalebe.apk 2>&1 | head -n 6 || true
  echo "Tamanho: $(stat -c %s MeuCalebe.apk) bytes"
  echo '```'
} > notas.md
cat notas.md

# 5) Publicar (o link .../releases/latest/download/MeuCalebe.apk sempre baixa a versão mais recente)
if [ -n "${GH_TOKEN:-}" ]; then
  [ -z "${GITHUB_REPOSITORY:-}" ] || export GH_REPO="$GITHUB_REPOSITORY"
  TAG="v1.0.${GITHUB_RUN_NUMBER:-1}"
  [ "${GITHUB_RUN_ATTEMPT:-1}" = "1" ] || TAG="$TAG-${GITHUB_RUN_ATTEMPT}"
  if [ "$MODO" = site ]; then TITULO="Meu Calebe $TAG"; ARQS="MeuCalebe.apk assetlinks.json"; else TITULO="Meu Calebe (demonstração) $TAG"; ARQS="MeuCalebe.apk"; fi
  gh release create "$TAG" $ARQS --title "$TITULO" --notes-file notas.md --latest
fi
