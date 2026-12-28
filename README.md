<p align="right"><b>Español</b> · <a href="README.en.md">English</a></p>

![No Spotlight USB: expulsa tus USB sin que Spotlight los bloquee](docs/portada-es.png)

# No Spotlight USB: evita que Spotlight bloquee tus USB en Mac

[![Última versión](https://img.shields.io/github/v/release/gonzalovalenzuela/no-spotlight-usb?label=versi%C3%B3n&color=6b46e5)](https://github.com/gonzalovalenzuela/no-spotlight-usb/releases/latest)
![macOS 13 o superior](https://img.shields.io/badge/macOS-13%20o%20superior-6b46e5)
![Apple Silicon e Intel](https://img.shields.io/badge/Apple%20Silicon-e%20Intel-6b46e5)
[![Licencia GPL-3.0](https://img.shields.io/badge/licencia-GPL--3.0-6b46e5)](LICENSE)

**¿Tu Mac no deja expulsar un pendrive, una microSD o un disco USB porque «está en uso»?** Muchas veces el culpable es Spotlight: el proceso `mds_stores` indexa la unidad y la mantiene ocupada.

No Spotlight USB evita que tu Mac indexe tu memoria USB o SD, de forma automática. Conectas el USB, la app lo marca para que Spotlight no lo indexe y después lo expulsas sin forzar nada.

### [Descargar la última versión](https://github.com/gonzalovalenzuela/no-spotlight-usb/releases/latest)

## Qué hace

| | |
|---|---|
| **Desactiva Spotlight en los USB** | Marca cada unidad USB o tarjeta SD al conectarla. |
| **Respeta tus discos** | Arrastra a la lista los que Spotlight sí debe indexar. |
| **Expulsa y explica** | Si el disco está ocupado, dice qué programa lo usa, cuando macOS lo informa, y permite forzar. |
| **Limpia archivos de macOS** | Borra `.DS_Store` y `._*` al expulsar, ideal para impresoras 3D, cámaras y Raspberry Pi. |
| **Borra el índice anterior** | Elimina el índice que Spotlight dejó en la unidad. |
| **Avisa** | Cuando marca un disco y cuando ya puedes retirarlo. |

Está en español e inglés, no recopila datos y solo se conecta a internet si activas la búsqueda de versiones nuevas.

## Capturas

<table>
  <tr>
    <th>Ventana</th>
    <th>Barra de menús</th>
  </tr>
  <tr>
    <td><img src="docs/ventana-es.png" width="420" alt="Ventana de No Spotlight USB con los discos excluidos y los USB conectados"></td>
    <td valign="top"><img src="docs/menu-es.png" width="318" alt="Menú de No Spotlight USB en la barra de menús del Mac"></td>
  </tr>
</table>

## Instalación

1. Descarga el `.zip` de la [última versión](https://github.com/gonzalovalenzuela/no-spotlight-usb/releases/latest) y descomprímelo.
2. Mueve **No Spotlight USB** a Aplicaciones.
3. Quita el bloqueo de macOS. La app no está notarizada por Apple; hazlo solo si confías en el código:

   ```bash
   xattr -dr com.apple.quarantine "/Applications/No Spotlight USB.app"
   ```

4. Ábrela y arrastra a la lista los discos que Spotlight **sí** debe indexar. **Hazlo antes de activar:** cualquier otro disco USB se marcará. Con la lista vacía no se marca ninguno.
5. Enciende **Activar**. Si macOS pide acceso a los volúmenes extraíbles, acéptalo.

## Opciones

Todas vienen apagadas:

- **Abrir al iniciar sesión:** deja la app en la barra de menús, sin mostrar la ventana.
- **Preguntar con discos nuevos:** pregunta si marcar o excluir cada unidad nueva. Sin respuesta en 2 minutos, no la toca.
- **Avisar al marcar un disco** y **Avisar al expulsar:** muestran una notificación.
- **Limpiar archivos de macOS al expulsar:** borra de forma definitiva los `.DS_Store` y `._*`, que pueden contener etiquetas y otros metadatos. No actúa en discos APFS ni HFS+, ni dentro de la papelera del disco.
- **Buscar versiones nuevas:** consulta GitHub una vez al día mientras la app está abierta. No descarga nada.

**Borrar índice…** aparece en los USB marcados que todavía tienen un índice. macOS pide permisos de administrador.

## Preguntas frecuentes

### ¿Por qué no puedo expulsar un USB en Mac?

Porque algún programa tiene archivos abiertos en la unidad. Puede ser una app, una ventana de Terminal ubicada en esa carpeta o Spotlight, que la está indexando con los procesos `mds` y `mds_stores`.

### ¿Cómo desactivo Spotlight solo en un disco USB?

Con un archivo vacío llamado `.metadata_never_index` en la raíz del disco. Esta app lo crea por ti en cada unidad que conectas.

### ¿Modifica mis archivos?

No. Solo agrega ese archivo oculto. La limpieza es opcional y borra únicamente archivos creados por macOS.

### ¿Tiene que estar abierta?

No. Un agente en segundo plano marca las unidades aunque salgas de la app.

### Conecté un USB y la primera vez siguió ocupado

Spotlight puede empezar a indexarlo antes de que exista el archivo. Surte efecto desde la siguiente conexión.

### ¿Cómo vuelvo a indexar un disco?

Arrástralo a la lista de excluidos, elige **Borrar** cuando la app lo pregunte y reconéctalo.

### Formateé un disco excluido

Su identificador (UUID) cambió: vuelve a arrastrarlo a la lista.

## Actualizar

Sal de la app, reemplázala, quita el bloqueo y ábrela de nuevo. La lista y las opciones se conservan. macOS puede pedir otra vez el permiso para los volúmenes extraíbles.

- **Desde la 1.1.0:** apaga el interruptor antes de reemplazar la app y enciéndelo después.
- **Desde la 1.0:** la app importa la lista de excluidos la primera vez que se abre. Al encender el interruptor reemplaza el agente anterior; después puedes borrar la app antigua de `~/Applications`.

## Desinstalar

Apaga el interruptor y **Abrir al iniciar sesión**, y sal de la app. Después bórrala, junto con su lista:

```bash
rm -r ~/Library/Application\ Support/No\ Spotlight\ USB
```

Los archivos `.metadata_never_index` ya creados quedan en cada unidad.

## Compilar

Requiere las herramientas de línea de comandos de Xcode (`xcode-select --install`). La app queda en `build/`.

```bash
./compilar.sh
```

La lista se guarda en `~/Library/Application Support/No Spotlight USB/excluidos.json` y el resultado de la última ejecución del agente, en `~/Library/Logs/no-spotlight-usb.log`.

## Licencia

[GPL-3.0](LICENSE). Si distribuyes una versión modificada, debes entregar también su código con la misma licencia.
