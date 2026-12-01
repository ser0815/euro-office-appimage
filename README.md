# Euro-Office AppImage (Inoffizieller Build)

Dieses Repository enthält ein automatisiertes Build-Skript sowie einen GitHub-Actions-Workflow, um aus stabilen Linux-Release-Archiven von [Euro-Office DesktopEditors](https://github.com/Euro-Office/DesktopEditors) ein **x86_64 AppImage** zu erstellen – inklusive Unterstützung für Updates über **Gear Lever**.

> **Hinweis / Disclaimer:**  
> Dies ist ein **inoffizielles Community-Projekt** und steht in keiner Verbindung zu den Entwicklern oder Markeninhabern von Euro-Office. Alle Marken, Namen und Icons gehören ihren jeweiligen Rechteinhabern. Sollten die Original-Entwickler künftig selbst ein offizielles AppImage bereitstellen, wird dieses Repository obsolet.

## Funktionsweise & Kompatibilität

- **Nur stabile Releases:** Sowohl der GitHub-Actions-Workflow (`.github/workflows/build-appimage.yml`) als auch das Build-Skript (`build-euro-office-appimage.sh`) filtern Pre-Releases (`alpha`, `beta`, `rc`, `dev`, `preview` sowie als Pre-Release markierte GitHub-Releases) heraus. Stabile Patch-Versionen wie `9.3.5-2` oder `9.3.8` werden unterstützt.
- **Abwärtskompatibilität:** Das Skript ermittelt das passende `x86_64`-Archiv über die GitHub-Release-API (mit Fallback auf das bekannte Namensschema), sucht `opt/`, `usr/`, Wrapper-Skript, `.desktop`-Datei und Icon flexibel im entpackten Archiv und setzt Ausführungsrechte sauber.
- **Automatisierung:** Der Workflow prüft täglich um **06:00 UTC** auf neue stabile Releases und veröffentlicht bei Bedarf automatisch ein neues GitHub-Release mit der `.AppImage`-Datei. Über *Run workflow* lässt sich bei Bedarf auch eine bestimmte stabile Version gezielt bauen.

## Installation & Updates mit Gear Lever

1. Lade die aktuelle `.AppImage`-Datei aus dem Bereich **Releases** dieses Repositories herunter (vorausgesetzt, das Repository ist öffentlich bzw. für Gear Lever zugänglich).
2. Öffne die Datei mit **Gear Lever** und wähle *Move to AppImage folder* / *Integrate*.
3. Zukünftige stabile Releases dieses Repositories können anschließend über Gear Lever aktualisiert werden. *(Bei einem privaten Repository muss der Download neuer AppImages ggf. manuell erfolgen.)*

## Lokales Bauen (optional)

Voraussetzungen (Debian/Ubuntu):

```bash
sudo apt install curl xz-utils squashfs-tools
```

Ausführen:

```bash
chmod +x build-euro-office-appimage.sh
./build-euro-office-appimage.sh 9.3.8
```

*(Ohne Versionsangabe wird standardmäßig die im Skript hinterlegte Version verwendet.)*

## Lizenzen

- **Build-Skript & Workflow:** Die Dateien `build-euro-office-appimage.sh` und `.github/workflows/build-appimage.yml` in diesem Repository stehen unter der **[MIT-Lizenz](LICENSE)**.
- **AppImage-Runtime:** Die in den fertigen `.AppImage`-Dateien eingebettete Laufzeitumgebung stammt aus [AppImage/type2-runtime](https://github.com/AppImage/type2-runtime) und steht unter der **MIT-Lizenz**.
- **Euro-Office / Enthaltene Software:** Die verpackten Anwendungsdateien stammen unverändert aus den Releases von [Euro-Office/DesktopEditors](https://github.com/Euro-Office/DesktopEditors) und unterliegen den dort geltenden Lizenzbedingungen (u. a. **AGPL-3.0** sowie weiteren Drittanbieter-Lizenzen im jeweiligen Release-Archiv). Der zugehörige Quellcode ist im Upstream-Repository verfügbar.
