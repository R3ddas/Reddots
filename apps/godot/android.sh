#!/usr/bin/env bash
# Deja Godot listo para exportar juegos a Android (sin Gradle: no hacen falta NDK, CMake ni Android
# Studio). Necesita godot y jdk17-openjdk (grupo Desarrollo de packages_opt.txt) y añade lo que no
# viene en ningún paquete, todo en la carpeta del usuario:
#   - las plantillas de exportación de Godot (sirven también para exportar a PC, web...);
#   - el SDK de Android, en ~/Android/Sdk;
#   - las rutas de Java y del SDK en los ajustes de Godot.
# Lo lanza install.sh. Se puede ejecutar tantas veces como se quiera: lo que ya está no se baja otra
# vez. Hay que repetirlo cuando se actualiza Godot, porque las plantillas tienen que ser de su misma
# versión. Antes de bajar nada pregunta, porque instalar el SDK supone aceptar la licencia de Google.
#
# Las claves de firma no se tocan ni se crean: solo se avisa si faltan (ver el final).
#
# Uso: apps/godot/android.sh
set -euo pipefail

java=/usr/lib/jvm/java-17-openjdk
sdk=~/Android/Sdk
# Las herramientas con las que se baja el resto del SDK (sdkmanager). El número y la suma salen de
# https://developer.android.com/studio#command-line-tools-only
toolsUrl=https://dl.google.com/android/repository/commandlinetools-linux-17093898_latest.zip
toolsSha1=004febf4fc1c08a429c3a8bb9811ce5b48c69652

if ! command -v godot &>/dev/null || [[ ! -x "$java/bin/java" ]]; then
    echo "Faltan godot o jdk17-openjdk: instálalos con install.sh (grupo Desarrollo)"
    exit 1
fi

# "4.8.stable.arch_linux.6b1d9928d" -> 4.8 (o 4.8.1 si es una versión de mantenimiento)
godotVersion=$(godot --version | tail -n 1)
if [[ ! "$godotVersion" =~ ^([0-9]+\.[0-9]+)(\.[0-9]+)?\.stable ]]; then
    echo "Godot $godotVersion no es una versión estable: baja sus plantillas desde el propio Godot"
    exit 1
fi
minor=${BASH_REMATCH[1]}                    # 4.8: los ajustes de Godot van por versión menor
version=$minor${BASH_REMATCH[2]}            # 4.8 o 4.8.1: las plantillas, por versión exacta
templatesRoot=~/.local/share/godot/export_templates
templates=$templatesRoot/$version.stable

templatesReady() { [[ "$(cat "$templates/version.txt" 2>/dev/null)" == "$version.stable" ]]; }

# Un valor de config.gradle, que viene dentro de las plantillas: ahí está qué versión del SDK usa
# cada Godot, así que no hay que cambiarla aquí a mano cuando se actualice
gradleValue() {
    bsdtar -xOf "$templates/android_source.zip" config.gradle |
        sed -nE "s/^[[:space:]]*$1[[:space:]]*:[[:space:]]*'?([0-9.]+)'?,.*/\1/p"
}
sdkVersions() {
    buildTools=$(gradleValue buildTools)
    platform=$(gradleValue compileSdk)
    if [[ -z "$buildTools" || -z "$platform" ]]; then
        echo "No encuentro qué versión del SDK de Android pide Godot $version"
        exit 1
    fi
}
sdkReady() {
    [[ -x "$sdk/platform-tools/adb" && -x "$sdk/build-tools/$buildTools/apksigner" &&
        -f "$sdk/platforms/android-$platform/android.jar" ]]
}

# Sin plantillas no se sabe aún qué SDK hace falta, pero en ese caso ya hay algo que bajar
ready=false
if templatesReady; then
    sdkVersions
    if sdkReady; then ready=true; fi
fi

if $ready; then
    echo "Plantillas de Godot $version y SDK de Android ya instalados"
else
    echo "Para exportar a Android con Godot $version se baja lo que falte de: las plantillas de Godot"
    echo "(1,4 GB, ocupan 2 GB) y el SDK de Android de Google (500 MB). El SDK tiene su propia licencia,"
    echo "y al instalarlo la aceptas: https://developer.android.com/studio/terms"
    if [[ ! -t 0 ]]; then
        echo "Sin terminal para preguntar: no se baja nada"
        exit 0
    fi
    read -r -p "¿Aceptas la licencia y lo bajas? [s/N] " answer
    if [[ ! "$answer" =~ ^[sS]$ ]]; then exit 0; fi

    # Todo se baja y se descomprime en una carpeta temporal y solo se mueve a su sitio cuando está
    # entero, así que si se corta no queda nada a medias. En ~/.cache y no en /tmp, que está en RAM.
    # Lo que hubiera incompleto en su sitio se aparta ahí también, y se va con ella al terminar
    tmp=~/.cache/reddots-godot
    rm -rf ~/.cache/reddots-godot
    mkdir -p "$tmp"
    trap 'rm -rf ~/.cache/reddots-godot' EXIT

    if ! templatesReady; then
        echo "Plantillas de Godot $version"
        url=https://github.com/godotengine/godot/releases/download/$version-stable
        file=Godot_v$version-stable_export_templates.tpz
        curl -fL --progress-bar -o "$tmp/$file" "$url/$file"
        curl -fsSL -o "$tmp/SHA512-SUMS.txt" "$url/SHA512-SUMS.txt"
        (cd "$tmp" && grep -F "  $file" SHA512-SUMS.txt | sha512sum --check --quiet -)
        bsdtar -xf "$tmp/$file" -C "$tmp"       # Un .tpz es un zip con todo dentro de templates/
        mkdir -p "$templatesRoot"
        if [[ -e "$templates" ]]; then mv "$templates" "$tmp/templates-old"; fi
        mv "$tmp/templates" "$templates"
        sdkVersions
    fi

    if ! sdkReady; then
        echo "SDK de Android (build-tools $buildTools, android-$platform)"
        if [[ ! -x "$sdk/cmdline-tools/latest/bin/sdkmanager" ]]; then
            curl -fL --progress-bar -o "$tmp/tools.zip" "$toolsUrl"
            echo "$toolsSha1  $tmp/tools.zip" | sha1sum --check --quiet -
            bsdtar -xf "$tmp/tools.zip" -C "$tmp"
            mkdir -p "$sdk/cmdline-tools"
            if [[ -e "$sdk/cmdline-tools/latest" ]]; then mv "$sdk/cmdline-tools/latest" "$tmp/tools-old"; fi
            mv "$tmp/cmdline-tools" "$sdk/cmdline-tools/latest"
        fi
        # Da la licencia por aceptada sin preguntar: por eso se pregunta arriba
        JAVA_HOME=$java "$sdk/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$sdk" --install \
            "platform-tools" "build-tools;$buildTools" "platforms;android-$platform"
    fi
fi

# Las de otras versiones no se borran (puede que tengas otro Godot), pero ocupan 2 GB cada una
for dir in "$templatesRoot"/*/; do
    if [[ "${dir%/}" != "$templates" ]]; then
        echo "Aviso: hay plantillas de otra versión de Godot; si ya no la usas, puedes borrar ${dir%/}"
    fi
done

echo "Ajustes de Godot"

# Pone en los ajustes la ruta "$2" en "$1", salvo que ya haya ahí una carpeta que existe
setPath() {
    local current
    current=$(sed -n "s|^$1 = \"\(.*\)\"\$|\1|p" "$settings")
    if [[ -n "$current" && -d "$current" ]]; then return; fi
    sed -i "\|^$1 = |d" "$settings"
    sed -i "/^\[resource\]/a $1 = \"$2\"" "$settings"
}

settings=~/.config/godot/editor_settings-$minor.tres
if pgrep -u "$(id -u)" -x godot &>/dev/null; then
    # Godot reescribe sus ajustes: si está abierto, pisaría lo que se cambie aquí
    echo "Aviso: Godot está abierto y no se tocan sus ajustes. Ciérralo y ejecuta apps/godot/android.sh"
else
    # Si esta versión aún no se ha abierto nunca, que los cree Godot: así copia los de la versión
    # anterior. Con el gestor de proyectos y no con el editor, que crearía una clave de firma
    if [[ ! -f "$settings" ]]; then
        godot --headless --project-manager --quit &>/dev/null || true
    fi
    if [[ -f "$settings" ]]; then
        setPath export/android/java_sdk_path "$java"
        setPath export/android/android_sdk_path "$sdk"
    else
        echo "Aviso: no encuentro $settings: pon las rutas de Java ($java) y del SDK ($sdk) en Godot"
    fi
fi

# Las claves con las que se firman los juegos. Android solo actualiza un juego si la clave es la
# misma con la que se instaló (con otra hay que desinstalarlo, y se pierde la partida), así que ni se
# crean aquí ni van en el repo: se copian a mano. La segunda la crea Godot, nueva, al abrir el editor
for key in ~/.android/debug.keystore ~/.local/share/godot/keystores/debug.keystore; do
    if [[ ! -f "$key" ]]; then
        echo "Aviso: falta la clave de firma $key. Si la tienes en otro equipo, cópiala antes de abrir Godot"
    fi
done
