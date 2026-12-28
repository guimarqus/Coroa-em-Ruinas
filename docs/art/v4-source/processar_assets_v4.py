#!/usr/bin/env python3
"""Processa os assets originais v4 gerados por IA (Muse, 2026-12-28).

Fontes (nesta pasta, fora do export Web):
  fundo-floresta-fonte.webp  1792x1008  floresta crepuscular pintada
  magos-folha-fonte.webp     2048x1024  4 magos sobre magenta sólido
  texturas-fonte.webp        1024x1024  madeira/pedra/gelo/pergaminho

Saídas otimizadas para o jogo (tamanhos reais de exibição):
  game/stages/forest_arena/art/fundo_floresta.png   1280x720 (1 camada)
  game/entities/characters/art/mago_*.png           altura ~384 px, alfa
  game/entities/pieces/art/{madeira,pedra,gelo}.png 256x256
  game/ui/theme/art/painel_pergaminho.png           256x256
  game/ui/theme/art/painel_madeira.png              256x256

Uso: python3 docs/art/v4-source/processar_assets_v4.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[3]
SRC = Path(__file__).resolve().parent
GAME = ROOT / "game"


def save(img: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, optimize=True)
    print(path.relative_to(ROOT), img.size, path.stat().st_size, "bytes")


def background() -> None:
    img = Image.open(SRC / "fundo-floresta-fonte.webp").convert("RGB")
    img = img.resize((1280, 720), Image.LANCZOS)
    # Fundo mais escuro/dessaturado que o primeiro plano (ART_DIRECTION):
    # escurece, dessatura e aplica vinheta assada (zero custo por frame).
    img = ImageEnhance.Brightness(img).enhance(0.82)
    img = ImageEnhance.Color(img).enhance(0.88)
    w, h = img.size
    y, x = np.mgrid[0:h, 0:w]
    dist = np.sqrt(((x - w / 2) / (w * 0.72)) ** 2 + ((y - h / 2) / (h * 0.78)) ** 2)
    vignette = np.clip(1.0 - 0.38 * np.clip(dist - 0.55, 0, None) ** 1.5, 0.55, 1.0)
    arr = (np.asarray(img).astype(np.float32) * vignette[..., None]).astype(np.uint8)
    save(Image.fromarray(arr), GAME / "stages/forest_arena/art/fundo_floresta.png")


def chroma_key(img: Image.Image) -> Image.Image:
    """Remove o magenta sólido com alfa suave + despill (tira o halo rosa)."""
    arr = np.asarray(img.convert("RGB")).astype(np.float32)
    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]
    # Distância ao magenta puro; alfa 0 no fundo, 1 longe dele.
    dist = np.sqrt((255 - r) ** 2 + g**2 + (255 - b) ** 2)
    alpha = np.clip((dist - 60.0) / 110.0, 0.0, 1.0)
    # Despill: onde R e B dominam G (resíduo magenta), aproxima da média.
    spill = np.clip(np.minimum(r, b) - g, 0, None) * (1.0 - alpha * 0.55)
    arr[..., 0] -= spill * 0.75
    arr[..., 2] -= spill * 0.75
    out = np.dstack([np.clip(arr, 0, 255), alpha * 255]).astype(np.uint8)
    result = Image.fromarray(out, "RGBA")
    # Suaviza a borda do alfa sem borrar as cores.
    a = result.split()[3].filter(ImageFilter.GaussianBlur(0.7))
    result.putalpha(a)
    return result


def mages() -> None:
    sheet = Image.open(SRC / "magos-folha-fonte.webp").convert("RGB")
    keyed = chroma_key(sheet)
    alpha = np.asarray(keyed.split()[3])
    # Colunas ocupadas: separa os 4 magos pelos vãos verticais vazios.
    occupied = (alpha > 24).sum(axis=0) > 4
    spans, start = [], None
    for i, occ in enumerate(occupied):
        if occ and start is None:
            start = i
        elif not occ and start is not None:
            if i - start > 60:
                spans.append((start, i))
            start = None
    if start is not None and len(occupied) - start > 60:
        spans.append((start, len(occupied)))
    print("faixas dos magos:", spans)
    assert len(spans) == 4, f"esperava 4 magos, achei {len(spans)}"
    names = ["mago_fogo", "mago_gelo", "maga_natureza", "mago_arcano"]
    for (x0, x1), name in zip(spans, names):
        crop = keyed.crop((max(0, x0 - 6), 0, min(keyed.width, x1 + 6), keyed.height))
        bbox = crop.split()[3].point(lambda v: 255 if v > 24 else 0).getbbox()
        crop = crop.crop(bbox)
        # Altura de exibição máxima ~230 px; 384 px dá nitidez sem peso.
        scale = 384 / crop.height
        crop = crop.resize((round(crop.width * scale), 384), Image.LANCZOS)
        save(crop, GAME / f"entities/characters/art/{name}.png")


def textures() -> None:
    sheet = Image.open(SRC / "texturas-fonte.webp").convert("RGB")
    half = sheet.width // 2
    quads = {
        "madeira": (0, 0), "pedra": (half, 0),
        "gelo": (0, half), "pergaminho": (half, half),
    }
    tiles = {}
    for name, (x, y) in quads.items():
        # Recorta o miolo do quadrante (evita a emenda entre quadrantes).
        tile = sheet.crop((x + 26, y + 26, x + half - 26, y + half - 26))
        tiles[name] = tile.resize((256, 256), Image.LANCZOS)
    save(tiles["madeira"], GAME / "entities/pieces/art/madeira.png")
    save(tiles["pedra"], GAME / "entities/pieces/art/pedra.png")
    save(tiles["gelo"], GAME / "entities/pieces/art/gelo.png")
    save(tiles["pergaminho"], GAME / "ui/theme/art/painel_pergaminho.png")
    save(tiles["madeira"], GAME / "ui/theme/art/painel_madeira.png")


if __name__ == "__main__":
    background()
    mages()
    textures()
