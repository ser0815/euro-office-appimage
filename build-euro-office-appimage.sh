#!/bin/bash
# Baut ein AppImage aus einem stabilen Euro-Office Desktop Editors Release-Archiv.
# Aufruf: ./build-euro-office-appimage.sh [VERSION]
set -euo pipefail

VERSION="${1:-9.3.8}"
VERSION="${VERSION#v}"

# Pre-Releases auch bei lokalem Aufruf ablehnen (-- verhindert Option-Parsing bei führendem '-')
if printf '%s\n' "$VERSION" | grep -qiE -- '-(alpha|beta|rc|dev|preview)'; then
  echo "Fehler: '$VERSION' ist ein Pre-Release. Nur stabile Versionen sind erlaubt." >&2
  exit 1
fi

TAG="v${VERSION}"
REPO="Euro-Office/DesktopEditors"
FALLBACK_URL="https://github.com/${REPO}/releases/download/${TAG}/euro-office-euro-office-${VERSION}-0-x86_64.tar.xz"
APPIMAGETOOL_URL="https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage"
OUT="Euro-Office-${VERSION}-x86_64.AppImage"
ROOT_DIR="$(pwd)"
WORK="${ROOT_DIR}/euro-office-build"

mkdir -p "$WORK" && cd "$WORK"

# 1. Release-Metadaten prüfen (Pre-Release-Flag auf GitHub + passendes Asset ermitteln)
URL=""
API_JSON="$(curl -fsSL "https://api.github.com/repos/${REPO}/releases/tags/${TAG}" 2>/dev/null || true)"
if [ -n "$API_JSON" ]; then
  if printf '%s' "$API_JSON" | grep -q '"prerelease"[[:space:]]*:[[:space:]]*true'; then
    echo "Fehler: Release '${TAG}' ist auf GitHub als Pre-Release markiert." >&2
    exit 1
  fi
  URL="$(printf '%s' "$API_JSON" | grep -oE 'https://[^"]+-x86_64\.tar\.xz' | head -n 1 || true)"
fi
URL="${URL:-$FALLBACK_URL}"

[ -f euro-office.tar.xz ] || curl -fL -o euro-office.tar.xz "$URL"
[ -x appimagetool ] || { curl -fL -o appimagetool "$APPIMAGETOOL_URL"; chmod +x appimagetool; }

rm -rf src AppDir
mkdir src AppDir
tar -xJf euro-office.tar.xz -C src

# 2. opt und usr flexibel übernehmen (abwärtskompatibel für ältere/verschachtelte Archive)
OPT_DIR="$(find src -maxdepth 3 -type d -name 'opt' | head -n 1 || true)"
USR_DIR="$(find src -maxdepth 3 -type d -name 'usr' | head -n 1 || true)"

if [ -z "$OPT_DIR" ] && [ -z "$USR_DIR" ]; then
  echo "Fehler: Weder 'opt' noch 'usr' im entpackten Archiv gefunden." >&2
  exit 1
fi

[ -n "$OPT_DIR" ] && cp -a "$OPT_DIR" AppDir/
[ -n "$USR_DIR" ] && cp -a "$USR_DIR" AppDir/

# 3. Startskript / AppRun erstellen (mit Fallback, falls Wrapper in älteren Releases fehlt)
BIN_PATH="$(find AppDir -maxdepth 4 -type f -name 'euro-office-euro-office' | head -n 1 || true)"
if [ -n "$BIN_PATH" ]; then
  chmod +x "$BIN_PATH"
  sed -e 's#^APP_PATH=.*#APP_PATH="$APPDIR/opt/euro-office/euro-office"#' \
      -e 's#SOURCE_DIR="/opt/euro-office/euro-office/#SOURCE_DIR="$APPDIR/opt/euro-office/euro-office/#' \
      "$BIN_PATH" > AppDir/AppRun
  sed -i '1a HERE="$(dirname "$(readlink -f "$0")")"\nAPPDIR="${APPDIR:-$HERE}"\nexport APPDIR' AppDir/AppRun
else
  cat > AppDir/AppRun <<'EOF'
#!/bin/sh
HERE="$(dirname "$(readlink -f "$0")")"
export APPDIR="${APPDIR:-$HERE}"
export LD_LIBRARY_PATH="$APPDIR/opt/euro-office/euro-office:${LD_LIBRARY_PATH:-}"
exec "$APPDIR/opt/euro-office/euro-office/euro-office" "$@"
EOF
fi
chmod +x AppDir/AppRun

# 4. .desktop-Datei und Icon suchen (inkl. Fallback)
DESKTOP_SRC="$(find AppDir -name '*euro-office*.desktop' | head -n 1 || true)"
if [ -n "$DESKTOP_SRC" ]; then
  sed -e 's#/usr/bin/euro-office-euro-office#AppRun#g' \
      -e 's#^Exec=.*#Exec=AppRun %U#' \
      "$DESKTOP_SRC" > AppDir/euro-office-euro-office.desktop
else
  cat > AppDir/euro-office-euro-office.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Euro-Office
Exec=AppRun %U
Icon=euro-office-euro-office
Categories=Office;
EOF
fi

ICON_SRC="$(find AppDir -path '*/icons/*' -name '*.png' | sort -r | head -n 1 || true)"
if [ -n "$ICON_SRC" ]; then
  cp "$ICON_SRC" AppDir/euro-office-euro-office.png
  cp AppDir/euro-office-euro-office.png AppDir/.DirIcon
fi

chmod -R a+rX AppDir
find AppDir/opt -type f -iname '*euro-office*' -exec chmod +x {} + 2>/dev/null || true

ARCH=x86_64 ./appimagetool --appimage-extract-and-run -n --comp zstd \
  -u "gh-releases-zsync|ser0815|euro-office-appimage|latest|*.AppImage.zsync" \
  AppDir "${ROOT_DIR}/${OUT}"
chmod +x "${ROOT_DIR}/${OUT}"

# .zsync-Datei sicher nach ROOT_DIR holen, falls appimagetool sie in WORK abgelegt hat
ZSYNC_OUT="${ROOT_DIR}/${OUT}.zsync"
if [ ! -f "$ZSYNC_OUT" ]; then
  if [ -f "${WORK}/${OUT}.zsync" ]; then
    cp "${WORK}/${OUT}.zsync" "$ZSYNC_OUT"
  else
    FOUND_ZSYNC="$(find "$WORK" "$ROOT_DIR" -maxdepth 2 -name '*.zsync' | head -n 1 || true)"
    if [ -n "$FOUND_ZSYNC" ]; then
      cp "$FOUND_ZSYNC" "$ZSYNC_OUT"
    fi
  fi
fi

echo
echo "Fertig: ${ROOT_DIR}/${OUT}"
echo "Zum Aufräumen: rm -rf '${WORK}'"
