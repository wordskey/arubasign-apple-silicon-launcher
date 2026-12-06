#!/bin/bash
# ArubaSign "ARM" per Mac Apple Silicon
#
# Costruisce, a partire dall'ArubaSign UFFICIALE gia' installato sul tuo Mac,
# una copia in cui l'INTERFACCIA gira nativa ARM (invece che emulata con Rosetta).
# Il motore di firma resta quello originale di Aruba, non viene modificato.
# Non viene toccata l'installazione ufficiale. Per tornare indietro basta
# cancellare la cartella di destinazione e usare l'app ufficiale.
#
# NOTA: configurazione NON supportata da Aruba. Tieni l'app ufficiale come riserva.
#
# Uso:  bash install-arubasign-arm.sh            (installa/aggiorna)
#       bash install-arubasign-arm.sh --remove   (rimuove la copia ARM)

set -euo pipefail

ELECTRON_VERSION="39.8.10"          # stessa versione di Chromium (142) dell'app originale
DEST="${DEST:-$HOME/Applications/ArubaSign-ARM}"
SRC="$HOME/.ArubaSign/ArubaSign"    # creata dall'app ufficiale al primo avvio
LAUNCHER="${LAUNCHER:-$HOME/Applications/ArubaSign ARM.app}"

die() { echo "ERRORE: $*" >&2; exit 1; }

if [ "${1:-}" = "--remove" ]; then
  pkill -f "$DEST" 2>/dev/null || true
  rm -rf "$DEST" "$LAUNCHER"
  echo "Rimosso. Usa l'app ufficiale ArubaSign."
  exit 0
fi

[ "$(uname -m)" = "arm64" ] || die "serve un Mac Apple Silicon (M1/M2/M3/M4/M5)."
[ -d "$SRC/runtime/jreMac64" ] && [ -d "$SRC/asp" ] && [ -f "$SRC/app/mac-x64/ArubaSign.app/Contents/Resources/app.asar" ] \
  || die "ArubaSign ufficiale non trovato. Installalo e aprilo almeno una volta, poi riesegui lo script."

# l'app non deve essere in esecuzione (usa la porta 50000)
pkill -f "$DEST" 2>/dev/null || true
pgrep -f "\.ArubaSign/ArubaSign/asp" >/dev/null && die "chiudi ArubaSign ufficiale e riprova."

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
ZIP="electron-v${ELECTRON_VERSION}-darwin-arm64.zip"
BASE="https://github.com/electron/electron/releases/download/v${ELECTRON_VERSION}"

echo "1/5 Scarico Electron ${ELECTRON_VERSION} (ARM, ~110 MB)..."
curl -fsSL -o "$TMP/$ZIP" "$BASE/$ZIP"
curl -fsSL -o "$TMP/SHASUMS256.txt" "$BASE/SHASUMS256.txt"
EXPECTED="$(grep " \*\?$ZIP\$" "$TMP/SHASUMS256.txt" | awk '{print $1}')"
ACTUAL="$(shasum -a 256 "$TMP/$ZIP" | awk '{print $1}')"
[ -n "$EXPECTED" ] && [ "$EXPECTED" = "$ACTUAL" ] || die "checksum di Electron non valido."

echo "2/5 Preparo la copia in $DEST ..."
rm -rf "$DEST"; mkdir -p "$DEST/app/mac-arm64" "$DEST/asp/mac-arm64" "$DEST/home/.ArubaSign"
unzip -q "$TMP/$ZIP" -d "$TMP/e"
cp -R "$TMP/e/Electron.app" "$DEST/app/mac-arm64/ArubaSign.app"
APP="$DEST/app/mac-arm64/ArubaSign.app/Contents"
cp "$SRC/app/mac-x64/ArubaSign.app/Contents/Resources/app.asar" "$APP/Resources/app.asar"
[ -f "$SRC/app/mac-x64/ArubaSign.app/Contents/Resources/icon.icns" ] && cp "$SRC/app/mac-x64/ArubaSign.app/Contents/Resources/icon.icns" "$APP/Resources/electron.icns"

echo "3/5 Copio il motore di firma dalla tua installazione ufficiale..."
cp -R "$SRC/asp/no-arch" "$DEST/asp/no-arch"
cp "$SRC/asp/mac-x64/ArubaSignPlatform.sh" "$SRC/asp/mac-x64/libaloader.dylib" "$DEST/asp/mac-arm64/"
cp -R "$SRC/asp/mac-x64/driver" "$DEST/asp/mac-arm64/driver"
mkdir -p "$DEST/runtime"; cp -R "$SRC/runtime/jreMac64" "$DEST/runtime/jreMac64"
rm -f "$DEST/runtime/jreMac64/bin/ArubaSignPlatform"
# conserva le impostazioni (utenza firma remota) se presenti
[ -f "$HOME/.ArubaSign/ArubaSign.properties" ] && cp "$HOME/.ArubaSign/ArubaSign.properties" "$DEST/home/.ArubaSign/"

# l'interfaccia controlla se il motore e' pronto ogni 20 s: lo portiamo a 0,5 s (avvio piu' rapido)
cat > "$DEST/app/mac-arm64/configuration.conf" <<'CONF'
{"logger":{"showDebug":true,"showInfo":true,"showWarn":true},
 "launchConfiguration":{"ASP_PORT_FILE":"asp_port.data","ASP_LOCK_FILE":"asp_port.lock",
  "CHECK_ASP_FILE_INTERVAL":500,"CHECK_ASP_FILE_MAX_RETRY":600,
  "CHECK_BE_READY_INTERVAL":500,"CHECK_BE_READY_MAX_RETRY":600}}
CONF

echo "4/5 Configuro e firmo l'app (firma ad-hoc locale)..."
# il nome dell'eseguibile deve essere ArubaSign, altrimenti parte in modalita' sviluppo
mv "$APP/MacOS/Electron" "$APP/MacOS/ArubaSign"
/usr/libexec/PlistBuddy -c "Set :CFBundleExecutable ArubaSign" "$APP/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleName ArubaSign" "$APP/Info.plist" || true
codesign --force --deep -s - "$DEST/app/mac-arm64/ArubaSign.app" >/dev/null 2>&1

echo "5/5 Creo l'icona 'ArubaSign ARM' in ~/Applications ..."
rm -rf "$LAUNCHER"; mkdir -p "$LAUNCHER/Contents/MacOS" "$LAUNCHER/Contents/Resources"
[ -f "$APP/Resources/electron.icns" ] && cp "$APP/Resources/electron.icns" "$LAUNCHER/Contents/Resources/icon.icns"
cat > "$LAUNCHER/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>ArubaSign ARM</string>
<key>CFBundleExecutable</key><string>run</string>
<key>CFBundleIdentifier</key><string>local.arubasign.arm</string>
<key>CFBundleIconFile</key><string>icon</string>
<key>CFBundlePackageType</key><string>APPL</string>
</dict></plist>
EOF
cat > "$LAUNCHER/Contents/MacOS/run" <<EOF
#!/bin/bash
cd "$DEST"
# avvia il motore subito, in parallelo al caricamento dell'interfaccia (avvio piu' rapido)
if ! pgrep -f "$DEST/runtime/jreMac64/bin/ArubaSignPlatform" >/dev/null; then
  JAVA_TOOL_OPTIONS="-XX:TieredStopAtLevel=1 -XX:+UseSerialGC -XX:-UsePerfData" nohup sh "$DEST/asp/mac-arm64/ArubaSignPlatform.sh" --workdir "$DEST/home/.ArubaSign" >/dev/null 2>&1 &
fi
HOME="$DEST/home" exec "$APP/MacOS/ArubaSign" "\$@"
EOF
chmod +x "$LAUNCHER/Contents/MacOS/run"
codesign --force -s - "$LAUNCHER" >/dev/null 2>&1 || true

echo
echo "Fatto. Apri 'ArubaSign ARM' da ~/Applications (o da Spotlight)."
echo "Dopo un aggiornamento di ArubaSign ufficiale, riesegui questo script."
