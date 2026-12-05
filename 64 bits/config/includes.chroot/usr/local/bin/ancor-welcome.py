#!/usr/bin/env python3
"""Ventana de bienvenida GTK3 de Ancor OS (solo activa en sesión Live-USB)."""

import os
import subprocess
import sys

import gi

gi.require_version("Gtk", "3.0")
from gi.repository import Gdk, GdkPixbuf, Gtk


def is_live_session() -> bool:
    if os.path.isdir("/run/live/medium") or os.path.isdir("/lib/live/mount/medium"):
        return True
    try:
        with open("/proc/cmdline", "r", encoding="utf-8") as cmdline:
            return "boot=live" in cmdline.read().split()
    except OSError:
        return False


class AncorWelcomeWindow(Gtk.Window):
    def __init__(self) -> None:
        super().__init__(title="Bienvenido a Ancor OS")
        self.set_default_size(520, 380)
        self.set_resizable(False)
        self.set_position(Gtk.WindowPosition.CENTER)
        self.set_border_width(0)

        icon_path = "/usr/share/ancor-os/icon.png"
        if os.path.isfile(icon_path):
            self.set_icon_from_file(icon_path)

        self._apply_css()

        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        self.add(root)

        # Cabecera con emblema propio de Ancor OS
        header = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        header.get_style_context().add_class("ancor-header")
        header.set_border_width(22)

        logo_path = "/usr/share/ancor-os/logo.png"
        if os.path.isfile(logo_path):
            pixbuf = GdkPixbuf.Pixbuf.new_from_file_at_scale(logo_path, 84, 84, True)
            logo_widget = Gtk.Image.new_from_pixbuf(pixbuf)
        else:
            logo_widget = Gtk.Image.new_from_icon_name("ancor-os", Gtk.IconSize.DIALOG)
        header.pack_start(logo_widget, False, False, 0)

        title = Gtk.Label()
        title.set_markup(
            "<span size='x-large' weight='bold'>Bienvenido a Ancor OS</span>"
        )
        header.pack_start(title, False, False, 0)

        meta = Gtk.Label(label="Debian 13 Trixie  ·  Xfce Ligero  ·  Sesión Live en RAM")
        meta.get_style_context().add_class("ancor-meta")
        header.pack_start(meta, False, False, 0)

        root.pack_start(header, False, False, 0)

        # Cuerpo y dos botones principales
        body = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=14)
        body.set_border_width(24)

        subtitle = Gtk.Label(
            label=(
                "Ancor OS está funcionando en memoria RAM.\n"
                "Ningún disco duro interno ha sido montado ni modificado."
            )
        )
        subtitle.set_justify(Gtk.Justification.CENTER)
        subtitle.set_line_wrap(True)
        subtitle.get_style_context().add_class("ancor-subtitle")
        body.pack_start(subtitle, False, False, 0)

        btn_install = Gtk.Button(label="Instalar Ancor OS")
        btn_install.set_size_request(-1, 48)
        btn_install.get_style_context().add_class("ancor-btn-primary")
        btn_install.connect("clicked", self.on_install_clicked)
        body.pack_start(btn_install, False, False, 0)

        btn_live = Gtk.Button(label="Usar solo en Live-USB (No tocar el disco)")
        btn_live.set_size_request(-1, 44)
        btn_live.get_style_context().add_class("ancor-btn-secondary")
        btn_live.connect("clicked", lambda _w: Gtk.main_quit())
        body.pack_start(btn_live, False, False, 0)

        root.pack_start(body, True, True, 0)

    def _apply_css(self) -> None:
        css = b"""
        window {
            background-color: #0f172a;
            color: #f1f5f9;
        }
        .ancor-header {
            background-color: #111c33;
            border-bottom: 1px solid #1e293b;
        }
        .ancor-meta {
            color: #38bdf8;
            font-size: 12px;
            font-weight: 600;
        }
        .ancor-subtitle {
            color: #94a3b8;
            font-size: 13px;
        }
        .ancor-btn-primary {
            background-image: none;
            background-color: #0284c7;
            color: #ffffff;
            border: 1px solid #38bdf8;
            border-radius: 6px;
            font-size: 14px;
            font-weight: bold;
        }
        .ancor-btn-primary:hover {
            background-color: #0ea5e9;
        }
        .ancor-btn-secondary {
            background-image: none;
            background-color: #1e293b;
            color: #e2e8f0;
            border: 1px solid #334155;
            border-radius: 6px;
            font-size: 13px;
            font-weight: 600;
        }
        .ancor-btn-secondary:hover {
            background-color: #334155;
        }
        """
        provider = Gtk.CssProvider()
        provider.load_from_data(css)
        Gtk.StyleContext.add_provider_for_screen(
            Gdk.Screen.get_default(),
            provider,
            Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION,
        )

    def on_install_clicked(self, _widget: Gtk.Button) -> None:
        subprocess.Popen(["pkexec", "calamares"])
        Gtk.main_quit()


def main() -> int:
    if not is_live_session():
        return 0
    win = AncorWelcomeWindow()
    win.connect("destroy", Gtk.main_quit)
    win.show_all()
    Gtk.main()
    return 0


if __name__ == "__main__":
    sys.exit(main())
