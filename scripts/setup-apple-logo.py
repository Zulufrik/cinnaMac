#!/usr/bin/python3
"""Gera e instala o logo Apple branco em /usr/share/pixmaps/apple-logo.png.

Opcional: o install.sh não depende dele e não mexe no greeter. Serve para quem
quiser usar o logo como ícone do Cinnamenu (menu-icon) ou em outro atalho.

Requisitos: Pillow (pip install pillow) e rodar como root (pkexec).
A imagem fonte deve ser colocada em assets/apple-logo-source.png
"""

import os
import shutil
import subprocess
import sys
from PIL import Image

SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "apple-logo-source.png")
SRC = os.path.abspath(SRC)
PIXMAP = "/usr/share/pixmaps/apple-logo.png"
HICOLOR = "/usr/share/icons/hicolor/256x256/apps/apple-logo.png"


def make_logo():
    im = Image.open(SRC).convert("RGBA")
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    side = max(im.size)
    pad = int(side * 0.08)
    canvas = Image.new("RGBA", (side + pad * 2, side + pad * 2), (0, 0, 0, 0))
    canvas.paste(im, ((canvas.width - im.width) // 2, (canvas.height - im.height) // 2), im)
    canvas = canvas.resize((256, 256), Image.LANCZOS)
    return canvas


def main():
    if os.geteuid() != 0:
        sys.exit("Rode como root (pkexec).")

    if not os.path.exists(SRC):
        sys.exit(f"Imagem fonte não encontrada: {SRC}\nColoque o logo da Apple em assets/apple-logo-source.png")

    logo = make_logo()
    os.makedirs(os.path.dirname(PIXMAP), exist_ok=True)
    os.makedirs(os.path.dirname(HICOLOR), exist_ok=True)
    logo.save(PIXMAP)
    logo.save(HICOLOR)
    os.chmod(PIXMAP, 0o644)
    os.chmod(HICOLOR, 0o644)
    print("Instalado:", PIXMAP)
    print("Instalado:", HICOLOR)

    subprocess.run(["gtk-update-icon-cache", "-f", "-t", "/usr/share/icons/hicolor"], check=False)
    return 0


if __name__ == "__main__":
    sys.exit(main())
