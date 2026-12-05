#!/usr/bin/env python3
"""Personalizador rápido de Ancor OS 1.1.0 (XFCE 4.18: Tema, Fondo, Rendimiento, Tienda)."""

import os
import shutil
import subprocess
import sys

import gi

gi.require_version("Gtk", "3.0")
from gi.repository import Gdk, Gtk


class AncorPersonalizarWindow(Gtk.Window):
    def __init__(self) -> None:
        super().__init__(title="Personalizar Ancor OS 1.1.0")
        self.set_default_size(560, 440)
        self.set_resizable(False)
        self.set_position(Gtk.WindowPosition.CENTER)

        icon_path = "/usr/share/ancor-os/icon.png"
        if os.path.isfile(icon_path):
            self.set_icon_from_file(icon_path)

        self._apply_css()

        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        self.add(root)

        header = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
        header.get_style_context().add_class("ancor-header")
        header.set_border_width(18)

        title = Gtk.Label()
        title.set_markup(
            "<span size='large' weight='bold'>Personalizar Ancor OS 1.1.0</span>"
        )
        title.set_halign(Gtk.Align.START)
        subtitle = Gtk.Label(
            label="Personaliza tema, fondo y rendimiento en equipos desde 4 GB DDR2."
        )
        subtitle.get_style_context().add_class("ancor-muted")
        subtitle.set_halign(Gtk.Align.START)

        header.pack_start(title, False, False, 0)
        header.pack_start(subtitle, False, False, 0)
        root.pack_start(header, False, False, 0)

        body = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=16)
        body.set_border_width(20)
        root.pack_start(body, True, True, 0)

        # 1. Tema visual (Oscuro / Claro)
        theme_lbl = Gtk.Label()
        theme_lbl.set_markup("<b>1. Tema visual del escritorio</b>")
        theme_lbl.set_halign(Gtk.Align.START)
        body.pack_start(theme_lbl, False, False, 0)

        theme_row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        btn_dark = Gtk.Button(label="Modo Oscuro (Arc-Dark)")
        btn_dark.get_style_context().add_class("ancor-btn")
        btn_dark.connect("clicked", lambda _w: self._set_theme(dark=True))

        btn_light = Gtk.Button(label="Modo Claro (Arc)")
        btn_light.get_style_context().add_class("ancor-btn")
        btn_light.connect("clicked", lambda _w: self._set_theme(dark=False))

        theme_row.pack_start(btn_dark, True, True, 0)
        theme_row.pack_start(btn_light, True, True, 0)
        body.pack_start(theme_row, False, False, 0)

        # 2. Perfil de rendimiento XFWM4
        perf_lbl = Gtk.Label()
        perf_lbl.set_markup("<b>2. Velocidad y efectos de ventanas</b>")
        perf_lbl.set_halign(Gtk.Align.START)
        body.pack_start(perf_lbl, False, False, 0)

        perf_row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        btn_lite = Gtk.Button(label="Máxima velocidad (Core 2 Duo / 4 GB)")
        btn_lite.get_style_context().add_class("ancor-btn")
        btn_lite.connect("clicked", lambda _w: self._set_compositor(enabled=False))

        btn_visual = Gtk.Button(label="Activar sombras y transparencias")
        btn_visual.get_style_context().add_class("ancor-btn")
        btn_visual.connect("clicked", lambda _w: self._set_compositor(enabled=True))

        perf_row.pack_start(btn_lite, True, True, 0)
        perf_row.pack_start(btn_visual, True, True, 0)
        body.pack_start(perf_row, False, False, 0)

        # 3. Fondo de pantalla
        wall_lbl = Gtk.Label()
        wall_lbl.set_markup("<b>3. Fondo de pantalla</b>")
        wall_lbl.set_halign(Gtk.Align.START)
        body.pack_start(wall_lbl, False, False, 0)

        wall_row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        btn_pick_wall = Gtk.Button(label="Elegir imagen personalizada...")
        btn_pick_wall.get_style_context().add_class("ancor-btn")
        btn_pick_wall.connect("clicked", self._choose_wallpaper)

        btn_reset_wall = Gtk.Button(label="Restaurar fondo Ancor OS")
        btn_reset_wall.get_style_context().add_class("ancor-btn")
        btn_reset_wall.connect(
            "clicked", lambda _w: self._apply_wallpaper("/usr/share/ancor-os/wallpaper.png")
        )

        wall_row.pack_start(btn_pick_wall, True, True, 0)
        wall_row.pack_start(btn_reset_wall, True, True, 0)
        body.pack_start(wall_row, False, False, 0)

        # 4. Accesos rápidos: Configuración XFCE y Tienda de aplicaciones
        tools_row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        tools_row.set_margin_top(6)

        btn_settings = Gtk.Button(label="Ajustes avanzados del sistema")
        btn_settings.get_style_context().add_class("ancor-btn-primary")
        btn_settings.connect("clicked", lambda _w: self._launch(["xfce4-settings-manager"]))

        btn_store = Gtk.Button(label="Abrir Tienda de aplicaciones")
        btn_store.get_style_context().add_class("ancor-btn-primary")
        btn_store.connect("clicked", lambda _w: self._launch(["gnome-software"]))

        tools_row.pack_start(btn_settings, True, True, 0)
        tools_row.pack_start(btn_store, True, True, 0)
        body.pack_start(tools_row, False, False, 0)

        self.lbl_status = Gtk.Label(label="Listo para personalizar Ancor OS.")
        self.lbl_status.get_style_context().add_class("ancor-status")
        self.lbl_status.set_halign(Gtk.Align.START)
        body.pack_end(self.lbl_status, False, False, 0)

    def _apply_css(self) -> None:
        css = b"""
        window {
            background-color: #1e242b;
            color: #eff0f1;
        }
        .ancor-header {
            background-color: #252c35;
            border-bottom: 1px solid #353f4b;
        }
        .ancor-muted {
            color: #b0bec5;
            font-size: 12px;
        }
        .ancor-status {
            color: #38bdf8;
            font-size: 12px;
            font-weight: 600;
        }
        .ancor-btn {
            background-image: none;
            background-color: #252c35;
            color: #eff0f1;
            border: 1px solid #475569;
            border-radius: 5px;
            padding: 8px 12px;
            font-weight: 600;
        }
        .ancor-btn:hover {
            background-color: #334155;
            border-color: #38bdf8;
        }
        .ancor-btn-primary {
            background-image: none;
            background-color: #0284c7;
            color: #ffffff;
            border: 1px solid #38bdf8;
            border-radius: 5px;
            padding: 9px 12px;
            font-weight: bold;
        }
        .ancor-btn-primary:hover {
            background-color: #0ea5e9;
        }
        """
        provider = Gtk.CssProvider()
        provider.load_from_data(css)
        Gtk.StyleContext.add_provider_for_screen(
            Gdk.Screen.get_default(),
            provider,
            Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION,
        )

    def _xfconf(self, channel: str, prop: str, val_type: str, value: str) -> None:
        if shutil.which("xfconf-query"):
            subprocess.run(
                ["xfconf-query", "-c", channel, "-p", prop, "-n", "-t", val_type, "-s", value],
                check=False,
            )

    def _set_theme(self, dark: bool) -> None:
        gtk_theme = "Arc-Dark" if dark else "Arc"
        icon_theme = "Papirus-Dark" if dark else "Papirus-Light"
        self._xfconf("xsettings", "/Net/ThemeName", "string", gtk_theme)
        self._xfconf("xsettings", "/Net/IconThemeName", "string", icon_theme)
        self._xfconf("xfwm4", "/general/theme", "string", gtk_theme)
        self._xfconf("xfce4-panel", "/panels/dark-mode", "bool", "true" if dark else "false")
        self.lbl_status.set_text("Tema oscuro aplicado." if dark else "Tema claro aplicado.")

    def _set_compositor(self, enabled: bool) -> None:
        self._xfconf("xfwm4", "/general/use_compositing", "bool", "true" if enabled else "false")
        self.lbl_status.set_text(
            "Sombras y transparencias activadas."
            if enabled
            else "Modo máxima velocidad activado (ideal 4 GB DDR2)."
        )

    def _apply_wallpaper(self, image_path: str) -> None:
        if not os.path.isfile(image_path):
            self.lbl_status.set_text("No se encontró la imagen seleccionada.")
            return
        if shutil.which("xfconf-query"):
            out = subprocess.check_output(
                ["xfconf-query", "-c", "xfce4-desktop", "-l"], text=True, stderr=subprocess.DEVNULL
            )
            props = [line.strip() for line in out.splitlines() if line.strip().endswith("/last-image")]
            if not props:
                props = ["/backdrop/screen0/monitor0/workspace0/last-image"]
            for p in props:
                self._xfconf("xfce4-desktop", p, "string", image_path)
            self.lbl_status.set_text("Fondo de pantalla actualizado.")

    def _choose_wallpaper(self, _widget: Gtk.Button) -> None:
        dialog = Gtk.FileChooserDialog(
            title="Seleccionar fondo de pantalla",
            parent=self,
            action=Gtk.FileChooserAction.OPEN,
        )
        dialog.add_buttons(
            Gtk.STOCK_CANCEL,
            Gtk.ResponseType.CANCEL,
            Gtk.STOCK_OPEN,
            Gtk.ResponseType.OK,
        )
        img_filter = Gtk.FileFilter()
        img_filter.set_name("Imágenes (PNG, JPG, WebP)")
        img_filter.add_mime_type("image/png")
        img_filter.add_mime_type("image/jpeg")
        img_filter.add_mime_type("image/webp")
        dialog.add_filter(img_filter)

        if dialog.run() == Gtk.ResponseType.OK:
            chosen = dialog.get_filename()
            if chosen:
                self._apply_wallpaper(chosen)
        dialog.destroy()

    def _launch(self, cmd: list[str]) -> None:
        if shutil.which(cmd[0]):
            subprocess.Popen(cmd)
        else:
            self.lbl_status.set_text(f"No se encontró el programa: {cmd[0]}")


def main() -> int:
    win = AncorPersonalizarWindow()
    win.connect("destroy", Gtk.main_quit)
    win.show_all()
    Gtk.main()
    return 0


if __name__ == "__main__":
    sys.exit(main())
