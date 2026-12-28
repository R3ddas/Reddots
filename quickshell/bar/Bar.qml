// La barra lateral izquierda con todos sus widgets. La crea shell.qml, una por
// pantalla de la barra (ver laptopScreen allí).

import Quickshell
import QtQuick
import QtQuick.Layouts              // Para usar RowLayout o ColumnLayout
import Quickshell.Services.UPower   // Para detectar si hay batería o no (y no mostrar el icono en un PC de mesa)
import qs.bar.settings              // El engranaje (SettingsToggle) y todo lo que se pliega con él
import qs.services

PanelWindow {
    id: root

    // Desde el menú de Reddots: abrir la chuleta de atajos. Quién la abre lo decide shell.qml
    signal keybindsRequested()

    anchors { top: true; bottom: true; left: true }
    implicitWidth: Geometry.sidebarWidth
    color: Theme.background

    ColumnLayout {
        id: barLayout
        anchors.fill: parent
        anchors.topMargin: 6
        anchors.bottomMargin: 6
        // La mitad del borde, en píxeles enteros: con un grosor impar, los iconos quedarían en medio píxel y, al
        // redondear su posición, los desplegables y etiquetas unidos a la barra saldrían 1 px separados del marco
        readonly property int halfBorder: Math.floor(Geometry.borderThickness / 2)
        anchors.leftMargin: 6 + halfBorder                     // Le sumo la mitad del borde que añade "Border"
        anchors.rightMargin: 6 - halfBorder                    // Le resto la mitad del borde que añade "Border"

        Reddots{                                            // Logo arriba del todo, siempre visible: chuleta de atajos y actualizar Reddots
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: 4                          // Algo de aire entre el logo y los workspaces
            onKeybindsRequested: root.keybindsRequested()
        }
        Workspaces{Layout.alignment: Qt.AlignHCenter}       // Cambiador de Workspaces
        Item {                                              // Hueco entre los workspaces y el grupo inferior (lo empuja hacia abajo); el reloj va dentro
            id: clockSpace
            Layout.fillHeight: true
            Layout.fillWidth: true
            Clock{                                          // Reloj
                anchors.horizontalCenter: parent.horizontalCenter
                // Centrado en la pantalla (el layout tiene el mismo margen arriba y abajo, así que su centro es el de la barra),
                // no entre los dos grupos. Sin salirse del hueco: si el grupo inferior crece tanto que lo taparía, sube lo justo
                y: Math.round(Math.max(0, Math.min(clockSpace.height - height, barLayout.height / 2 - height / 2 - clockSpace.y)))
            }
        }
        BarColumn {
            Tray{Layout.alignment: Qt.AlignHCenter}         // Bandeja del sistema (iconos de Steam, Teams...); sin apps no ocupa sitio
            Volume{Layout.alignment: Qt.AlignHCenter}       // Volumen
            Network{Layout.alignment: Qt.AlignHCenter}      // Wifi
            Bluetooths{Layout.alignment: Qt.AlignHCenter}   // Bluetooth
            Loader{
                active: UPower.displayDevice.isPresent      // Solo se instancia si hay una batería real (en un PC no se crea el widget)
                sourceComponent: Battery{}
                Layout.alignment: Qt.AlignHCenter
            }
            SettingsToggle{id: settingsToggle; Layout.alignment: Qt.AlignHCenter}  // Muestra/oculta el grupo de configuración de debajo
            BarColumn {
                visible: settingsToggle.expanded                     // Oculto, el layout no le reserva hueco
                SystemStats{Layout.alignment: Qt.AlignHCenter}       // Uso del sistema: procesador, memoria, gráfica y temperaturas; y las notificaciones
                Screenshot{Layout.alignment: Qt.AlignHCenter}        // Capturas de pantalla
                GeometrySettings{Layout.alignment: Qt.AlignHCenter}  // Medidas de la barra, el borde, los desplegables y las ventanas (Geometry.qml)
                ThemeSettings{Layout.alignment: Qt.AlignHCenter}     // Selector de tema de color (Theme.qml)
                WallpaperSettings{Layout.alignment: Qt.AlignHCenter} // Selector de fondo de pantalla (Wallpaper.qml)
                SettingsToggle{controls: settingsToggle; Layout.alignment: Qt.AlignHCenter}  // Copia del engranaje al final del grupo: se oculta con él y hace lo mismo
            }
        }
        Power{Layout.alignment: Qt.AlignHCenter}            // Apagar / Suspender
    }
}
