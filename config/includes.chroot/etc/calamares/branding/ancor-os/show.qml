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
            color: "#0f172a"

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
                    text: "Instalando Ancor OS"
                    color: "#f1f5f9"
                    font.pixelSize: 22
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }

                Text {
                    text: "Basado en Debian 13 (Trixie) con escritorio Xfce ultraligero.\nObserva la barra inferior para seguir el porcentaje exacto de progreso."
                    color: "#94a3b8"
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
            color: "#0f172a"

            Column {
                anchors.centerIn: parent
                spacing: 12
                width: parent.width * 0.82

                Text {
                    text: "Fluidez en equipos modestos y modernos"
                    color: "#38bdf8"
                    font.pixelSize: 20
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }

                Text {
                    text: "Compresión zram en RAM, protección earlyoom, firmware amplio\ny compatibilidad con archivos NTFS y exFAT desde el primer arranque."
                    color: "#94a3b8"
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
            color: "#0f172a"

            Column {
                anchors.centerIn: parent
                spacing: 12
                width: parent.width * 0.82

                Text {
                    text: "Listo para trabajar desde el primer minuto"
                    color: "#38bdf8"
                    font.pixelSize: 20
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }

                Text {
                    text: "Firefox ESR en español, LibreOffice, VLC, Thunar, Xarchiver, Evince, Ristretto y GParted."
                    color: "#94a3b8"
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
