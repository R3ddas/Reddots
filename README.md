# Reddots

Primero hay que instalar CachyOS con Hyprland (sin Noctalia).

Para descargarlo:

```bash
git clone https://github.com/R3ddas/Reddots.git ~/Reddots
```

Para instalarlo:

```bash
cd ~/Reddots
chmod +x install.sh update.sh
./install.sh
```

Para actualizarlo, usa **Actualizar Reddots** en el menú del icono de Reddots (arriba de la barra). Baja los cambios del repo y ejecuta `update.sh`, que actualiza el sistema y se asegura de que esté todo lo que necesita Reddots (`packages.txt`, enlaces de la config...). No instala ni quita ninguna otra app: si has desinstalado algo de `packages_opt.txt` o has vuelto a instalar Firefox, se queda así. Desde un terminal es lo mismo que:

```bash
git pull
./update.sh
```

También borra los instaladores antiguos, que si no se van acumulando: de los paquetes de los repos se quedan las 2 últimas versiones (para poder volver a la anterior si algo sale mal) y de los de AUR, ninguna de las que acaba de instalar. De lo que ya no está instalado tampoco se guarda nada en la caché de pacman.

**Instalar Reddots**, en el mismo menú, baja los cambios y vuelve a pasar `install.sh` entero: pregunta por los opcionales que no tengas y vuelve a quitar los que sobran.

## Si algo falla

- **La actualización del sistema (`paru -Syu`) falla por una dependencia de toolkit.** Fuerza a que Hyprland y hyprtoolkit salgan los dos del repositorio `extra`:

  ```bash
  sudo pacman -Syu extra/hyprtoolkit
  ```

- **Las descargas van muy lentas.** Actualiza la lista de servidores de CachyOS por los más rápidos desde donde estés:

  ```bash
  sudo cachyos-rate-mirrors
  ```

- **La pantalla de bloqueo no deja entrar (o se queda de un color liso).** No hay gestor de inicio de sesión: el equipo entra solo en la TTY1 y la contraseña la pide la pantalla de bloqueo de Quickshell. Si falla, pasa a otra TTY con `Ctrl + Alt + F2`, entra con tu usuario y vuelve a lanzar Quickshell en la sesión de Hyprland (vuelve a pedir la contraseña):

  ```bash
  hyprctl --instance 0 dispatch 'hl.dsp.exec_cmd("quickshell")'
  ```

- **Secure Boot (por ejemplo para el anticheat de Windows en dual boot).** `install.sh` no lo activa: registrar las claves exige poner la BIOS en Setup Mode a mano y, si algo sale mal, el equipo no arranca. Se hace una vez con `sbctl` (crear claves, firmar GRUB y los kernels, `sbctl enroll-keys -m` para conservar las de Microsoft) y se activa después en la BIOS. Cuando ya está activo, `install.sh` instala `/etc/pacman.d/hooks/95-grub-secureboot.hook`, que repite `grub-install` y vuelve a firmar GRUB cada vez que se actualiza el paquete `grub`. Si no quieres el hook, borra ese archivo.

- **Prefieres que la TTY1 vuelva a pedir usuario y contraseña.** Quita el inicio automático (solo lo vuelve a poner `install.sh`, no las actualizaciones; la pantalla de bloqueo saldría igual después de entrar):

  ```bash
  sudo rm /etc/systemd/system/getty@tty1.service.d/autologin.conf
  ```

- **No quieres que el idioma del sistema cambie con el de Reddots.** Al cambiar el idioma en el menú del icono de Reddots también cambian los textos del sistema (solo los textos: fechas, números y moneda siguen igual), del todo al reiniciar la sesión. Para que el sistema vuelva a su idioma de siempre, borra el archivo donde se apunta y reinicia la sesión:

  ```bash
  rm ~/.local/state/reddots/lc_messages
  ```

## IA de imágenes

Es el grupo **IA** de `packages_opt.txt` (Krita y Stability Matrix), igual en un equipo con NVIDIA que con AMD: la gráfica solo cambia lo que instala Stability Matrix (CUDA o ROCm). Con Krita instalado, `install.sh` le añade el plugin [Krita AI Diffusion](https://github.com/Acly/krita-ai-diffusion), en la versión hecha para el Krita que haya (y lo actualiza si vuelves a pasarlo).

La primera vez, a mano:

1. **Stability Matrix** (en el lanzador). Al arrancar, elige una carpeta de biblioteca en tu home (por ejemplo `~/StabilityMatrix`), no el modo portable: ahí van ComfyUI y los modelos, decenas de GB. Luego **Paquetes > Añadir paquete > ComfyUI**: detecta la gráfica y pone PyTorch con CUDA o ROCm.
2. **Modelos.** En **Model Browser** buscas en CivitAI y Hugging Face los modelos que otros han entrenado para cada estilo (fotorrealista, anime, ilustración...) y los LoRA para afinarlos, y Stability Matrix los deja en su sitio. Fíjate en el modelo base de cada uno (SDXL, Illustrious, Pony, Flux...): los LoRA tienen que ser del mismo. Para empezar, SDXL o Illustrious van bien en 16 GB de VRAM y en la gráfica del portátil (con menos de 8 GB, mejor los `.gguf`).
3. **Generar.** Arranca ComfyUI con **Launch** y abre la web que da (`http://127.0.0.1:8188`). Stability Matrix también tiene su propia pestaña **Inference**, más sencilla, que usa ese mismo ComfyUI.
4. **Editar en Krita.** Para que el plugin use ese ComfyUI (y sus modelos) en vez de montar el suyo, con ComfyUI parado:

   ```bash
   ~/Reddots/apps/krita/comfyui-krita.sh
   ```

   Instala los nodos que pide el plugin y baja sus modelos auxiliares de SDXL (para otros modelos base, mira las opciones al principio del script). Después arranca ComfyUI, abre Krita, **Configuración > Paneles > AI Image Generation**, y en su configuración, **Conexión > Custom Server** con `http://127.0.0.1:8188`. Si falta algo, el plugin dice qué al conectar.

Si ComfyUI no arranca en la AMD con un error de HIP o de `gfx1101`, añade en Stability Matrix (rueda del paquete > Variables de entorno) `HSA_OVERRIDE_GFX_VERSION=11.0.0`.

## Exportar juegos de Godot a Android

Con el grupo **Desarrollo** de `packages_opt.txt` (Godot y Java 17), `install.sh` baja lo que falta para generar el APK: las plantillas de exportación de Godot (1,4 GB) y el SDK de Android (500 MB, en `~/Android/Sdk`). Antes pregunta, porque instalar el SDK supone aceptar [la licencia de Google](https://developer.android.com/studio/terms). También pone las rutas de Java y del SDK en los ajustes de Godot.

Las plantillas tienen que ser de la misma versión que Godot. Cuando se actualice, cierra Godot y ejecuta:

```bash
~/Reddots/apps/godot/android.sh
```

Las **claves de firma** se copian a mano desde el otro equipo o desde una copia privada (nunca en este repo), antes de abrir Godot por primera vez. Con otra clave, Android no deja actualizar un juego ya instalado: hay que desinstalarlo y se pierde la partida.

- `~/.local/share/godot/keystores/debug.keystore`: la que usa Godot al exportar en debug. Si no está, Godot crea una nueva al abrir el editor.
- `~/.android/debug.keystore`: la de los proyectos cuyo preset de exportación apunta a ella.

## Qué hay en cada carpeta

- `hypr/`: configuración de Hyprland (en Lua: `hyprland.lua` y los atajos en `keybinds.lua`).
- `quickshell/`: la interfaz (barra, lanzador, notificaciones, fondo...). Todo arranca en `shell.qml`.
  - `bar/`: la barra lateral (`Bar.qml`) y sus widgets; en `bar/settings/`, el engranaje y todo lo que se pliega con él (uso del sistema, capturas, medidas, tema y brillo, y fondo).
  - `windows/`: ventanas y capas sueltas: fondo, borde, lanzador, portapapeles, notificaciones, pantalla de bloqueo (Super + L)...
  - `services/`: singletons con el estado compartido (tema, medidas, fondo, uso del sistema, idioma...), sin nada visible. Las traducciones al inglés están en `services/en.json`: la interfaz se pasa de español a inglés desde el menú del icono de Reddots.
  - `components/`: piezas comunes con las que se montan las demás (icono de la barra, desplegable, slider...).
  - `scripts/`: los scripts que lanza la interfaz.
  - `assets/`: el icono de Reddots y la configuración de PAM con la que la pantalla de bloqueo comprueba la contraseña (`assets/pam/lock`).
- `apps/`: configuración de cada programa, una carpeta por programa (`alacritty/`, `fish/`, `fastfetch/`, `godot/`, `krita/`, `vscode/`). En `godot/android.sh`, lo que prepara Godot para exportar a Android. En `krita/comfyui-krita.sh`, lo que conecta el plugin de IA de Krita al ComfyUI de Stability Matrix. En `vscode/extensions.txt` están sus extensiones: si VS Code está instalado, `install.sh` las instala todas sin preguntar.
- `wallpapers/`: los fondos de pantalla.
- `lib.sh`: funciones que comparten `update.sh`, `install.sh` y los scripts de la barra.
- `packages.txt`: los paquetes que necesita Reddots; los instala `update.sh`, así que vuelven en cada actualización.
- `packages_opt.txt`: las apps (Chrome, VS Code, LaTeX, impresoras, Steam...); solo las ofrece `install.sh`, que pregunta antes de instalarlas.
- `packages_remove.txt`: los que sobran (Firefox, Kitty, Dolphin...); solo los quita `install.sh`. Las apps que no salen en el lanzador se eligen desde él, con la rueda junto al buscador.
