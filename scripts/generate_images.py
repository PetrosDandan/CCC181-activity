from pathlib import Path

from PIL import Image, ImageDraw


BASE = Path(__file__).resolve().parents[1] / "docs" / "week3"
WIRE = BASE / "wireframes"
SCREENSHOTS = BASE / "screenshots"

WIRE.mkdir(parents=True, exist_ok=True)
SCREENSHOTS.mkdir(parents=True, exist_ok=True)


def make_image(path: Path, width: int, height: int, title: str, screen: str) -> None:
    image = Image.new("RGB", (width, height), "white")
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, width, 55), fill="#166534")
    draw.text((20, 18), "CampusQueue", fill="white")
    draw.text((20, 75), title, fill="#202020")

    if screen == "join":
        draw.rectangle((20, 110, width - 20, 150), outline="#777777")
        draw.text((30, 122), "Name", fill="#777777")
        draw.rectangle((20, 170, width - 20, 210), outline="#777777")
        draw.text((30, 182), "Service", fill="#777777")
        draw.rectangle((20, 230, width - 20, 280), fill="#166534")
        draw.text((30, 248), "Get a ticket", fill="white")
    elif screen == "ticket":
        draw.text((20, 110), "YOUR TICKET", fill="#777777")
        draw.text((20, 140), "#1", fill="#166534")
        draw.rectangle((20, 210, width - 20, 300), outline="#777777")
        draw.text((30, 225), "Waiting", fill="#202020")
        draw.text((30, 260), "1 person ahead of you", fill="#202020")
    else:
        draw.rectangle((20, 110, width - 20, 150), outline="#777777")
        draw.text((30, 122), "Call next - ticket #1", fill="#202020")
        draw.rectangle((20, 170, width - 20, height - 40), outline="#777777")
        draw.text(
            (30, 185),
            "Number | Name | Service | Status | Actions",
            fill="#202020",
        )

    image.save(path)


for screen in ("join", "ticket", "staff"):
    for width, height, suffix in ((375, 667, "phone"), (1200, 800, "laptop")):
        persona = "Mika / FR-01" if screen == "join" else "Mika / FR-02, FR-05"
        if screen == "staff":
            persona = "Alex / FR-03, FR-04, FR-06"
        make_image(
            WIRE / f"{screen}-{suffix}.png",
            width,
            height,
            f"{screen.upper()} - {suffix.upper()} / {persona}",
            screen,
        )
        make_image(
            SCREENSHOTS / f"{screen}-{suffix}.png",
            width,
            height,
            f"{screen.upper()} / {suffix} screenshot",
            screen,
        )
