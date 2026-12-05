#!/usr/bin/env python3
"""Ventana de bienvenida GTK3 de Ancor OS (solo activa en sesión Live-USB)."""

import os
import re
import subprocess
import sys

import gi

gi.require_version("Gtk", "3.0")
from gi.repository import Gdk, GdkPixbuf, Gtk


USERNAME_RE = re.compile(r"^[a-z_][a-z0-9_-]{0,31}$")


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
        self.set_default_size(600, 480)
        self.set_resizable(False)
        self.set_position(Gtk.WindowPosition.CENTER)
        self.set_border_width(0)

        icon_path = "/usr/share/ancor-os/icon.png"
        if os.path.isfile(icon_path):
            self.set_icon_from_file(icon_path)

        self._apply_css()

        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        self.add(root)

        # Cabecera estilo Plasma Breeze
        header = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        header.get_style_context().add_class("ancor-header")
        header.set_border_width(20)

        logo_path = "/usr/share/ancor-os/logo.png"
        if os.path.isfile(logo_path):
            try:
                pixbuf = GdkPixbuf.Pixbuf.new_from_file_at_scale(
                    logo_path, 80, 80, True
                )
                logo_widget = Gtk.Image.new_from_pixbuf(pixbuf)
            except Exception:
                logo_widget = Gtk.Image.new_from_icon_name(
                    "computer", Gtk.IconSize.DIALOG
                )
        else:
            logo_widget = Gtk.Image.new_from_icon_name(
                "computer", Gtk.IconSize.DIALOG
            )
        header.pack_start(logo_widget, False, False, 0)

        title = Gtk.Label()
        title.set_markup(
            "<span size='x-large' weight='bold'>Bienvenido a Ancor OS 1.1.0</span>"
        )
        title.set_justify(Gtk.Justification.CENTER)
        header.pack_start(title, False, False, 0)

        meta = Gtk.Label(
            label="Debian 12 Bookworm (32 bits)  ·  XFCE 4.18 Ligero  ·  Tienda"
        )
        meta.get_style_context().add_class("ancor-meta")
        header.pack_start(meta, False, False, 0)

        root.pack_start(header, False, False, 0)

        # Stack de vistas: elección inicial <-> crear cuenta Live-USB
        self.stack = Gtk.Stack()
        self.stack.set_transition_type(Gtk.StackTransitionType.SLIDE_LEFT_RIGHT)
        self.stack.set_transition_duration(180)
        root.pack_start(self.stack, True, True, 0)

        self.stack.add_named(self._build_choice_page(), "choice")
        self.stack.add_named(self._build_live_user_page(), "live_user")
        self.stack.set_visible_child_name("choice")

    def _build_choice_page(self) -> Gtk.Box:
        body = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=16)
        body.set_border_width(24)

        subtitle = Gtk.Label(
            label=(
                "Estás ejecutando Ancor OS completamente en memoria RAM.\n"
                "Ningún disco duro de tu equipo ha sido montado ni modificado.\n"
                "Elige si quieres instalarlo ahora o configurar tu usuario para usar el Live-USB."
            )
        )
        subtitle.set_justify(Gtk.Justification.CENTER)
        subtitle.set_line_wrap(True)
        subtitle.get_style_context().add_class("ancor-subtitle")
        body.pack_start(subtitle, False, False, 0)

        buttons_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        buttons_box.set_margin_top(6)

        btn_install = Gtk.Button(label="Instalar Ancor OS en este ordenador")
        btn_install.set_size_request(-1, 50)
        btn_install.get_style_context().add_class("ancor-btn-primary")
        btn_install.connect("clicked", self.on_install_clicked)
        buttons_box.pack_start(btn_install, False, False, 0)

        btn_live = Gtk.Button(
            label="Usar solo en Live-USB (No tocar el ordenador)"
        )
        btn_live.set_size_request(-1, 48)
        btn_live.get_style_context().add_class("ancor-btn-secondary")
        btn_live.connect("clicked", self.on_open_live_user_form)
        buttons_box.pack_start(btn_live, False, False, 0)

        body.pack_start(buttons_box, False, False, 0)
        return body

    def _build_live_user_page(self) -> Gtk.Box:
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        box.set_border_width(22)

        info = Gtk.Label(
            label="Configura tu cuenta temporal en memoria RAM (no toca el disco duro):"
        )
        info.get_style_context().add_class("ancor-subtitle")
        info.set_halign(Gtk.Align.START)
        box.pack_start(info, False, False, 0)

        grid = Gtk.Grid()
        grid.set_row_spacing(10)
        grid.set_column_spacing(12)

        lbl_name = Gtk.Label(label="Nombre para mostrar:")
        lbl_name.set_halign(Gtk.Align.END)
        self.entry_fullname = Gtk.Entry()
        self.entry_fullname.set_placeholder_text("Ej. Ana López")
        self.entry_fullname.set_hexpand(True)
        self.entry_fullname.connect("changed", self.on_fullname_changed)

        lbl_user = Gtk.Label(label="Usuario:")
        lbl_user.set_halign(Gtk.Align.END)
        self.entry_username = Gtk.Entry()
        self.entry_username.set_placeholder_text("Ej. ana (minúsculas, sin espacios)")
        self.entry_username.set_hexpand(True)
        self.entry_username.connect("changed", self.on_username_edited)
        self._username_manually_edited = False

        lbl_pass = Gtk.Label(label="Contraseña:")
        lbl_pass.set_halign(Gtk.Align.END)
        self.entry_password = Gtk.Entry()
        self.entry_password.set_visibility(False)
        self.entry_password.set_placeholder_text("Tu contraseña para esta sesión")
        self.entry_password.set_hexpand(True)

        lbl_pass2 = Gtk.Label(label="Repetir contraseña:")
        lbl_pass2.set_halign(Gtk.Align.END)
        self.entry_password2 = Gtk.Entry()
        self.entry_password2.set_visibility(False)
        self.entry_password2.set_placeholder_text("Confirma la contraseña")
        self.entry_password2.set_hexpand(True)

        grid.attach(lbl_name, 0, 0, 1, 1)
        grid.attach(self.entry_fullname, 1, 0, 1, 1)
        grid.attach(lbl_user, 0, 1, 1, 1)
        grid.attach(self.entry_username, 1, 1, 1, 1)
        grid.attach(lbl_pass, 0, 2, 1, 1)
        grid.attach(self.entry_password, 1, 2, 1, 1)
        grid.attach(lbl_pass2, 0, 3, 1, 1)
        grid.attach(self.entry_password2, 1, 3, 1, 1)
        box.pack_start(grid, False, False, 0)

        self.lbl_error = Gtk.Label(label="")
        self.lbl_error.get_style_context().add_class("ancor-error")
        self.lbl_error.set_halign(Gtk.Align.START)
        box.pack_start(self.lbl_error, False, False, 0)

        actions = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        btn_back = Gtk.Button(label="Volver")
        btn_back.get_style_context().add_class("ancor-btn-secondary")
        btn_back.connect("clicked", lambda _w: self.stack.set_visible_child_name("choice"))

        btn_start = Gtk.Button(label="Entrar en Live-USB con esta cuenta")
        btn_start.get_style_context().add_class("ancor-btn-primary")
        btn_start.connect("clicked", self.on_apply_live_user)

        actions.pack_start(btn_back, False, False, 0)
        actions.pack_end(btn_start, True, True, 0)
        box.pack_end(actions, False, False, 0)
        return box

    def _apply_css(self) -> None:
        css = b"""
        window {
            background-color: #1b1e20;
            color: #eff0f1;
        }
        entry {
            background-color: #232629;
            color: #eff0f1;
            border: 1px solid #4d5359;
            border-radius: 5px;
            padding: 7px 10px;
        }
        entry:focus {
            border-color: #3daee9;
        }
        .ancor-header {
            background-color: #232629;
            border-bottom: 1px solid #31363b;
        }
        .ancor-meta {
            color: #3daee9;
            font-size: 12px;
            font-weight: 600;
        }
        .ancor-subtitle {
            color: #bdc3c7;
            font-size: 13px;
        }
        .ancor-error {
            color: #f87171;
            font-size: 12px;
            font-weight: 600;
        }
        .ancor-btn-primary {
            background-image: none;
            background-color: #2980b9;
            color: #ffffff;
            border: 1px solid #3daee9;
            border-radius: 6px;
            font-size: 14px;
            font-weight: bold;
            padding: 10px 18px;
        }
        .ancor-btn-primary:hover {
            background-color: #3daee9;
        }
        .ancor-btn-secondary {
            background-image: none;
            background-color: #232629;
            color: #eff0f1;
            border: 1px solid #4d5359;
            border-radius: 6px;
            font-size: 13px;
            font-weight: 600;
            padding: 10px 18px;
        }
        .ancor-btn-secondary:hover {
            background-color: #31363b;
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

    def on_open_live_user_form(self, _widget: Gtk.Button) -> None:
        self.lbl_error.set_text("")
        self.stack.set_visible_child_name("live_user")
        self.entry_fullname.grab_focus()

    def on_fullname_changed(self, widget: Gtk.Entry) -> None:
        if self._username_manually_edited:
            return
        raw = widget.get_text().strip().lower()
        suggested = re.sub(r"[^a-z0-9_-]", "", raw.split()[0]) if raw else ""
        if suggested and not re.match(r"^[a-z_]", suggested):
            suggested = "u" + suggested
        self.entry_username.handler_block_by_func(self.on_username_edited)
        self.entry_username.set_text(suggested[:24])
        self.entry_username.handler_unblock_by_func(self.on_username_edited)

    def on_username_edited(self, _widget: Gtk.Entry) -> None:
        self._username_manually_edited = bool(self.entry_username.get_text().strip())

    def on_apply_live_user(self, _widget: Gtk.Button) -> None:
        fullname = self.entry_fullname.get_text().strip()
        username = self.entry_username.get_text().strip()
        pw1 = self.entry_password.get_text()
        pw2 = self.entry_password2.get_text()

        if not fullname:
            self.lbl_error.set_text("Escribe un nombre para mostrar.")
            return
        if not USERNAME_RE.match(username):
            self.lbl_error.set_text(
                "Usuario inválido: usa solo minúsculas, números, guion o guion bajo (empezando por letra)."
            )
            return
        if not pw1:
            self.lbl_error.set_text("Introduce una contraseña.")
            return
        if pw1 != pw2:
            self.lbl_error.set_text("Las contraseñas no coinciden.")
            return

        payload = f"{fullname}\n{username}\n{pw1}\n"
        try:
            subprocess.run(
                ["sudo", "/usr/local/bin/ancor-setup-live-user.sh"],
                input=payload,
                text=True,
                check=True,
            )
            Gtk.main_quit()
        except subprocess.CalledProcessError:
            self.lbl_error.set_text("No se pudo configurar la cuenta en memoria RAM.")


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
