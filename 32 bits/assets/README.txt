Coloca aquí tus archivos gráficos propios antes de ejecutar `sudo ./build.sh`:

- `logo.png`      -> Logo principal mostrado en la ventana de bienvenida GTK3 y Calamares (recomendado 256x256 PNG con transparencia).
- `wallpaper.png` -> Fondo del escritorio Xfce, pantalla de inicio LightDM y menús de arranque GRUB/ISOLINUX (recomendado 1920x1080 PNG).
- `icon.png`      -> Icono del acceso directo "Instalar Ancor OS" y menú del sistema (recomendado 128x128 PNG con transparencia).

Si falta cualquiera de estos archivos, `build.sh` genera un recurso PNG de respaldo automáticamente sin detener la compilación.
