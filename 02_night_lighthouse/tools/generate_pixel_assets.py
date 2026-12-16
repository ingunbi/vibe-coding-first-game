"""Generate all pixel art sprite sheets for Night Sea Lighthouse from assets/palette.json."""
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
PALETTE_PATH = ROOT / "assets" / "palette.json"
SPRITES_DIR = ROOT / "assets" / "sprites"
PREVIEW_PATH = ROOT / "tests" / "sprite_sheet_preview.png"


def hex_to_rgba(h: str) -> tuple[int, int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def load_palette() -> dict[str, tuple[int, int, int, int]]:
    data = json.loads(PALETTE_PATH.read_text(encoding="utf-8"))
    p = {k: hex_to_rgba(v) for k, v in data["colors"].items()}
    p["."] = (0, 0, 0, 0)
    return p


def draw_ascii(img: Image.Image, ox: int, oy: int, rows: list[str], cmap: dict[str, tuple[int, int, int, int]]) -> None:
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            col = cmap.get(ch)
            if col and col[3] > 0:
                px[ox + x, oy + y] = col


def make_keeper_sheet(cmap: dict) -> Image.Image:
    # 4 frames of 16x24 -> 64x24
    img = Image.new("RGBA", (64, 24), (0, 0, 0, 0))
    frames = [
        # Frame 0: Idle 1
        [
            "................",
            "................",
            ".....MMMM.......",
            "....MMSSMM......",
            "....MDDDDM......",
            "....MDM.DM......",
            ".....MMMM.......",
            "....MSSSSM......",
            "...MMSSSSMM..L..",
            "...MSSSSSSMLML..",
            "...MSSSSSS.LLL..",
            "...MSSSSSS..L...",
            "....MSSSSM......",
            "....MSSSSM......",
            "....MSSSSM......",
            ".....MS.SM......",
            ".....MS.SM......",
            ".....MD.DM......",
            ".....MD.DM......",
            "....MMD.DMM.....",
            "................",
            "................",
            "................",
            "................",
        ],
        # Frame 1: Idle 2 (lantern gentle bob)
        [
            "................",
            "................",
            "................",
            ".....MMMM.......",
            "....MMSSMM......",
            "....MDDDDM......",
            "....MDM.DM......",
            ".....MMMM....L..",
            "....MSSSSM.LML..",
            "...MMSSSSMMLLL..",
            "...MSSSSSS..L...",
            "...MSSSSSS......",
            "....MSSSSM......",
            "....MSSSSM......",
            "....MSSSSM......",
            ".....MS.SM......",
            ".....MS.SM......",
            ".....MD.DM......",
            ".....MD.DM......",
            "....MMD.DMM.....",
            "................",
            "................",
            "................",
            "................",
        ],
        # Frame 2: Walk A
        [
            "................",
            "................",
            ".....MMMM.......",
            "....MMSSMM......",
            "....MDDDDM......",
            "....MDM.DM......",
            ".....MMMM.......",
            "....MSSSSM...L..",
            "...MMSSSSMMLML..",
            "...MSSSSSS.LLL..",
            "...MSSSSSS..L...",
            "....MSSSSM......",
            "....MSSSSM......",
            "....MSSSSM......",
            "....MS..SM......",
            "...MS....SM.....",
            "...MD....DM.....",
            "..MMD....DMM....",
            "................",
            "................",
            "................",
            "................",
            "................",
            "................",
        ],
        # Frame 3: Walk B
        [
            "................",
            "................",
            "................",
            ".....MMMM.......",
            "....MMSSMM......",
            "....MDDDDM......",
            "....MDM.DM......",
            ".....MMMM.......",
            "....MSSSSM..L...",
            "...MMSSSSMMLML..",
            "...MSSSSSS.LLL..",
            "...MSSSSSS..L...",
            "....MSSSSM......",
            "....MSSSSM......",
            ".....MSSM.......",
            ".....MSSM.......",
            ".....MDDM.......",
            ".....MD.DM......",
            "....MMD.MM......",
            "................",
            "................",
            "................",
            "................",
            "................",
        ],
    ]
    for idx, f in enumerate(frames):
        draw_ascii(img, idx * 16, 0, f, cmap)
    return img


def make_lighthouse_sheet(cmap: dict) -> Image.Image:
    # 2 frames of 48x96 -> 96x96 (0: unlit, 1: lit)
    img = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
    px = img.load()
    for frame in range(2):
        ox = frame * 48
        lit = frame == 1
        # Dome roof (y=6..17)
        for y in range(6, 18):
            half = max(1, int((y - 5) * 0.9))
            for x in range(24 - half, 24 + half + 1):
                px[ox + x, y] = cmap["S"] if x < 24 else cmap["B"]
        px[ox + 24, 4] = cmap["M"]
        px[ox + 24, 5] = cmap["M"]
        # Lantern glass room (y=18..29)
        for y in range(18, 30):
            for x in range(16, 33):
                if x in (16, 20, 28, 32) or y in (18, 29):
                    px[ox + x, y] = cmap["D"]
                else:
                    px[ox + x, y] = cmap["L"] if lit else cmap["B"]
        if lit:
            # Bright core inside lantern
            for y in range(21, 27):
                for x in range(21, 28):
                    px[ox + x, y] = cmap["M"]
        # Gallery balcony (y=30..34)
        for y in range(30, 35):
            for x in range(12, 37):
                if y == 34 or y == 30 or x % 4 == 0:
                    px[ox + x, y] = cmap["M"] if y == 34 else cmap["S"]
        # Tapered tower body with horizontal stripes (y=35..91)
        for y in range(35, 92):
            t = (y - 35) / 57.0
            half = int(9 + t * 7)
            stripe = ((y - 35) // 11) % 2 == 0
            for x in range(24 - half, 24 + half + 1):
                if x == 24 - half or x == 24 + half:
                    px[ox + x, y] = cmap["D"]
                elif stripe:
                    px[ox + x, y] = cmap["M"] if x < 24 + half - 3 else cmap["S"]
                else:
                    px[ox + x, y] = cmap["S"] if x < 24 + half - 3 else cmap["B"]
        # Small tower windows
        for wy in (48, 66):
            for y in range(wy, wy + 5):
                for x in range(22, 27):
                    px[ox + x, y] = cmap["L"] if lit else cmap["D"]
        # Door at base (y=78..91)
        for y in range(78, 92):
            for x in range(20, 29):
                px[ox + x, y] = cmap["D"] if (x in (20, 28) or y == 78) else cmap["B"]
        px[ox + 26, 85] = cmap["L"]
        # Stone base plinth (y=92..95)
        for y in range(92, 96):
            for x in range(6, 43):
                px[ox + x, y] = cmap["S"] if y == 92 else cmap["B"]
    return img


def make_props_sheet(cmap: dict) -> Image.Image:
    # 4 tiles of 16x16 -> 64x16: match, note signpost, stone stair, railing
    img = Image.new("RGBA", (64, 16), (0, 0, 0, 0))
    match_tile = [
        "................",
        "................",
        ".......LL.......",
        "......LLLL......",
        "......LLLL......",
        ".......MM.......",
        ".......MM.......",
        "......MSSM......",
        "......MSSM......",
        "......MSSM......",
        "......MSSM......",
        "......MSSM......",
        "......MSSM......",
        ".......DD.......",
        "................",
        "................",
    ]
    note_tile = [
        "................",
        "....MMMMMMMM....",
        "...MSSSSSSSSM...",
        "...MSMMMMMMSM...",
        "...MSSSSSSSSM...",
        "...MSMMMM.SSM...",
        "...MSSSSSSSSM...",
        "....MMMMMMMM....",
        ".......SS.......",
        ".......SS.......",
        ".......SS.......",
        ".......SS.......",
        ".......SS.......",
        "......BBBB......",
        "................",
        "................",
    ]
    stair_tile = [
        "MMMMMMMMMMMMMMMM",
        "SSSSSSSSSSSSSSSS",
        "SSBSBSSSSBSBSSSS",
        "BBBBBBBBBBBBBBBB",
        "BBBBBBBBBBBBBBBB",
        "BBBBBBBBBBBBBBBB",
        "BBDBBBBBBBDBBBBB",
        "BBBBBBBBBBBBBBBB",
        "DDDDDDDDDDDDDDDD",
        "DDDDDDDDDDDDDDDD",
        "DDDDDDDDDDDDDDDD",
        "DDDDDDDDDDDDDDDD",
        "DDDDDDDDDDDDDDDD",
        "DDDDDDDDDDDDDDDD",
        "DDDDDDDDDDDDDDDD",
        "DDDDDDDDDDDDDDDD",
    ]
    rail_tile = [
        "................",
        "................",
        "................",
        "................",
        "..MM........MM..",
        "MMMMMMMMMMMMMMMM",
        "..SS........SS..",
        "..SS........SS..",
        "..SS........SS..",
        "SSSSSSSSSSSSSSSS",
        "..SS........SS..",
        "..SS........SS..",
        "..SS........SS..",
        "..BB........BB..",
        "..BB........BB..",
        "................",
    ]
    for i, t in enumerate([match_tile, note_tile, stair_tile, rail_tile]):
        draw_ascii(img, i * 16, 0, t, cmap)
    return img


def make_moon_waves(cmap: dict) -> Image.Image:
    # 64x32: top-left 16x16 crescent moon, bottom 3 wave strips (16px wide each)
    img = Image.new("RGBA", (64, 32), (0, 0, 0, 0))
    moon = [
        ".....MMMMM......",
        "...MMMMMMMM.....",
        "..MMMMM.........",
        ".MMMM...........",
        ".MMM............",
        "MMMM............",
        "MMM.............",
        "MMM.............",
        "MMM.............",
        "MMMM............",
        ".MMM............",
        ".MMMM...........",
        "..MMMMM.........",
        "...MMMMMMMM.....",
        ".....MMMMM......",
        "................",
    ]
    draw_ascii(img, 0, 0, moon, cmap)
    waves = [
        "..MMM......MM...",
        ".....MMMM.......",
        ".MM.......MMM...",
    ]
    for i, w in enumerate(waves):
        draw_ascii(img, i * 16, 20, [w], cmap)
    return img


def main() -> None:
    pal = load_palette()
    cmap = {
        "D": pal["night_deep"],
        "B": pal["sea_mid"],
        "S": pal["stone_slate"],
        "M": pal["moon_light"],
        "L": pal["lantern_warm"],
    }
    SPRITES_DIR.mkdir(parents=True, exist_ok=True)
    keeper = make_keeper_sheet(cmap)
    lighthouse = make_lighthouse_sheet(cmap)
    props = make_props_sheet(cmap)
    moon = make_moon_waves(cmap)

    keeper.save(SPRITES_DIR / "keeper_sheet.png")
    lighthouse.save(SPRITES_DIR / "lighthouse_sheet.png")
    props.save(SPRITES_DIR / "props_sheet.png")
    moon.save(SPRITES_DIR / "moon_waves.png")

    # Build a 4x scaled inspection sheet for human review
    sheet = Image.new("RGBA", (220, 120), pal["night_deep"])
    sheet.paste(keeper, (8, 12), keeper)
    sheet.paste(props, (8, 48), props)
    sheet.paste(moon, (8, 76), moon)
    sheet.paste(lighthouse, (108, 12), lighthouse)
    preview = sheet.resize((sheet.width * 4, sheet.height * 4), Image.NEAREST)
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
    preview.save(PREVIEW_PATH)
    print("Generated 4 sprite sheets + 4x preview:", PREVIEW_PATH)


if __name__ == "__main__":
    main()
