# Pulse Note

`app_icon.svg` is the original KGMusic symbol and artwork source. Its warm
coral-to-berry gradient, continuous silhouette and single waveform-shaped
flag distinguish it without borrowing another app's artwork.

Run `python3 tool/export_brand_icon.py` with Inkscape and Pillow installed.
Commit the SVG and regenerated assets together. The Android adaptive icon
uses the platform mask and a separate transparent foreground (the same note
provides its monochrome layer); legacy Android, Flutter, Windows, and Linux
keep the continuous tile outline. The exporter rejects any glyph alpha
outside Android's 66/108 dp adaptive safe circle.

Android 12+ renders the system splash with the launcher icon; older
supported Android uses a centered branded drawable, and Flutter shares the
same asset for the login and boot screen. The native notification icon
keeps a tintable monochrome glyph.
