import QtQuick 2.0
import calamares.slideshow 1.0

Presentation {
    id: presentation

    Timer {
        id: advanceTimer
        interval: 6000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#1b1e20"

            Column {
                anchors.centerIn: parent
                spacing: 14
                width: parent.width * 0.82

                Image {
                    source: "file:///usr/share/ancor-os/logo.png"
                    width: 88
                    height: 88
                    fillMode: Image.PreserveAspectFit
                    anchors.horizontalCenter: parent.horizontalCenter
                }

                Text {
                    text: "Instalando Ancor OS 1.1.0"
                    color: "#eff0f1"
                    font.pixelSize: 22
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }

                Text {
                    text: "Copiando el sistema rápido XFCE 4.18 (32 bits) y Chromium en tu disco duro.\nObserva la barra inferior para seguir el porcentaje exacto de progreso."
                    color: "#bdc3c7"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#1b1e20"

            Column {
                anchors.centerIn: parent
                spacing: 12
                width: parent.width * 0.82

                Text {
                    text: "Tienda de aplicaciones y Personalización"
                    color: "#3daee9"
                    font.pixelSize: 20
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }

                Text {
                    text: "Instala programas con un clic desde la Tienda (APT + Flathub)\ny personaliza tema, fondo y velocidad desde Personalizar Ancor OS."
                    color: "#bdc3c7"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#1b1e20"

            Column {
                anchors.centerIn: parent
                spacing: 12
                width: parent.width * 0.82

                Text {
                    text: "Rápido incluso en Core 2 Duo y 4 GB DDR2"
                    color: "#3daee9"
                    font.pixelSize: 20
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }

                Text {
                    text: "Compresión zram, protección earlyoom, Chromium, LibreOffice y VLC.\nMás información y descargas en https://ancor-os.blogspot.com/"
                    color: "#bdc3c7"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }
            }
        }
    }

    function onActivate() {
        presentation.currentSlide = 0;
        advanceTimer.restart();
    }

    function onLeave() {
        advanceTimer.stop();
    }
}
