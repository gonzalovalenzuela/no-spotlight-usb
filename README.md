# No Spotlight USB

App para macOS que evita que Spotlight indexe las unidades USB y las deje ocupadas al expulsarlas.

Al iniciar sesión y cada vez que se monta un volumen, crea un archivo oculto y vacío, `.metadata_never_index`, en la raíz de cada volumen USB con escritura. Los discos excluidos no se tocan. Con la lista de excluidos vacía, no hace nada.

Requiere macOS 13 o superior.

## Uso

1. Copia `No Spotlight USB.app` a la carpeta Aplicaciones y ábrela.
2. Arrastra a la lista los discos que Spotlight **sí** debe indexar. **Hazlo antes de activar:** cualquier otro disco USB se marcará.
3. Activa el interruptor. Si macOS pide autorizar el ítem de inicio o el acceso a los volúmenes extraíbles, acéptalo.

Al agregar un disco que ya estaba marcado, la app pregunta si borra el archivo. Al quitar un disco de la lista, se marca en el próximo montaje o inicio de sesión.

La lista se guarda en `~/Library/Application Support/No Spotlight USB/excluidos.json` y se conserva al actualizar la app. El resultado de la última ejecución queda en `~/Library/Logs/no-spotlight-usb.log`.

## Compilar

Requiere las herramientas de línea de comandos de Xcode (`xcode-select --install`).

```bash
./compilar.sh
```

La app queda en `build/`.

## Actualizar

Desactiva el interruptor, reemplaza la app y vuelve a activarlo. macOS puede pedir de nuevo el permiso.

Desde la versión 1.0, quita antes el agente anterior. La app importa la lista de excluidos la primera vez que se abre:

```bash
launchctl bootout gui/$(id -u)/local.no-spotlight-usb
rm ~/Library/LaunchAgents/local.no-spotlight-usb.plist
rm -r ~/Applications/No\ Spotlight\ USB.app
```

## Notas

- La primera vez que conectas una unidad, Spotlight puede empezar a indexarla antes de que exista el archivo. Surte efecto desde la siguiente conexión.
- Si formateas un disco excluido, su UUID cambia y hay que volver a arrastrarlo.

## Desinstalar

Desactiva el interruptor, borra la app y su lista:

```bash
rm -r ~/Library/Application\ Support/No\ Spotlight\ USB
```

Los archivos `.metadata_never_index` ya creados quedan en cada unidad.

## Licencia

[GPL-3.0](LICENSE). Si distribuyes una versión modificada, debes entregar también su código con la misma licencia.
