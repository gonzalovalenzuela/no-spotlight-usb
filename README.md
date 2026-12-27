# no-spotlight-usb

LaunchAgent para macOS que evita que Spotlight indexe las unidades USB y las deje ocupadas al expulsarlas.

Al iniciar sesión y cada vez que se monta un volumen, crea un archivo oculto y vacío, `.metadata_never_index`, en la raíz de cada volumen USB con escritura. Los discos de la lista de exclusión no se tocan. Sin esa lista, no hace nada.

## Requisitos

- macOS
- Herramientas de línea de comandos de Xcode (`xcode-select --install`)

## Lista de exclusión

Copia el ejemplo:

```bash
mkdir -p ~/.config/no-spotlight-usb && cp excluidos.ejemplo.txt ~/.config/no-spotlight-usb/excluidos.txt
```

Edita `~/.config/no-spotlight-usb/excluidos.txt` y pon una línea por disco, con su UUID y un nombre. **Hazlo antes de instalar:** cualquier disco USB que no esté en la lista se marcará.

Para obtener el UUID de un disco:

```bash
diskutil info /Volumes/NOMBRE | grep "Volume UUID"
```

## Instalación

Desde la carpeta del repositorio:

```bash
APP="$HOME/Applications/No Spotlight USB.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" ~/Library/LaunchAgents
xcrun clang -Wall -Wextra -Werror -O2 launcher.c -o "$APP/Contents/MacOS/launcher"
cp Info.plist "$APP/Contents/"
cp no-spotlight-usb "$APP/Contents/Resources/"
codesign --force --sign - "$APP"
cp local.no-spotlight-usb.plist ~/Library/LaunchAgents/
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/local.no-spotlight-usb.plist
```

Si macOS pide acceso a los volúmenes extraíbles, acéptalo. El resultado de la última ejecución queda en `~/Library/Logs/no-spotlight-usb.log`.

## Notas

- La primera vez que conectas una unidad, Spotlight puede empezar a indexarla antes de que exista el archivo. Surte efecto desde la siguiente conexión.
- Para volver a indexar una unidad, agrégala a la lista, borra su `.metadata_never_index` y reconéctala.
- Si formateas un disco excluido, su UUID cambia y hay que actualizar la lista.
- El script va dentro de una app porque macOS no muestra el aviso de permiso para sus propios binarios, como `/bin/zsh`.

## Desinstalación

```bash
launchctl bootout gui/$(id -u)/local.no-spotlight-usb
rm -r ~/Library/LaunchAgents/local.no-spotlight-usb.plist ~/Applications/No\ Spotlight\ USB.app ~/.config/no-spotlight-usb
```

Los archivos `.metadata_never_index` ya creados quedan en cada unidad.

## Licencia

[GPL-3.0](LICENSE). Si distribuyes una versión modificada, debes entregar también su código con la misma licencia.
