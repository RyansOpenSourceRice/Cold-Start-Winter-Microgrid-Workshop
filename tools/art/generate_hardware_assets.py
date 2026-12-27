#!/usr/bin/env python3
"""Generate original lever-connector hardware sprites for Cold Start.

Run from the repository root:
    python3 tools/art/generate_hardware_assets.py

Only Python's standard library is used. The output is committed under
game/assets/hardware/ and imported by Godot as crisp SVG textures.
"""
from pathlib import Path
from math import cos, sin, radians

OUT = Path(__file__).resolve().parents[2] / "game" / "assets" / "hardware"

# Sprite geometry (logical units; BoardView stretches each sprite into its
# connector rect). Port x positions match BoardView's (i+1)/(ports+1) rule.
CONFIGS = [
    {"ports": 2, "w": 220, "h": 100, "port_w": 30, "port_h": 12},
    {"ports": 5, "w": 240, "h": 68, "port_w": 22, "port_h": 9},
]


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def rounded_rect(x, y, w, h, r, fill, stroke="none", sw=0, extra=""):
    return (
        f'<rect x="{x:.2f}" y="{y:.2f}" width="{w:.2f}" height="{h:.2f}" '
        f'rx="{r:.2f}" ry="{r:.2f}" fill="{fill}" stroke="{stroke}" '
        f'stroke-width="{sw}" {extra}/>'
    )


def line(x1, y1, x2, y2, stroke, sw, extra=""):
    return (
        f'<line x1="{x1:.2f}" y1="{y1:.2f}" x2="{x2:.2f}" y2="{y2:.2f}" '
        f'stroke="{stroke}" stroke-width="{sw}" stroke-linecap="round" {extra}/>'
    )


def circle(cx, cy, r, fill, stroke="none", sw=0):
    return (
        f'<circle cx="{cx:.2f}" cy="{cy:.2f}" r="{r:.2f}" fill="{fill}" '
        f'stroke="{stroke}" stroke-width="{sw}"/>'
    )


def lever(cx, hinge_y, angle_deg, length, width, closed):
    """One hinged orange lever, rotated around its pivot pin."""
    tip_x = cx + sin(radians(angle_deg)) * length
    tip_y = hinge_y - cos(radians(angle_deg)) * length
    # The group rotates an upright handle; closed handles point down over the port.
    if closed:
        body = rounded_rect(cx - width / 2, hinge_y - 1, width, length + 5, width * 0.42, "url(#leverGrad)", "#7a4d16", 2.2)
        grip = ''.join(
            line(cx - width * 0.27, hinge_y + 8 + j * 5.0, cx + width * 0.27, hinge_y + 8 + j * 5.0, "#a6651c", 1.8)
            for j in range(4)
        )
        highlight = rounded_rect(cx - width / 2 + 3, hinge_y + 3, width * 0.26, length - 3, width * 0.14, "#f8d58e", extra='opacity="0.78"')
        foot = (
            rounded_rect(cx - width * 0.56, hinge_y + length - 2, width * 1.12, 7, 3.5, "#d88f2e", "#744713", 1.2)
            + line(cx - width * 0.46, hinge_y + length + 1.5, cx + width * 0.46, hinge_y + length + 1.5, "#ffe2a4", 1.3)
        )
        return body + grip + highlight + foot
    # Open lever stands up and tilts outward, exposing the port and contact cage.
    transform = f'transform="rotate({angle_deg:.2f} {cx:.2f} {hinge_y:.2f})"'
    inner = (
        rounded_rect(cx - width / 2, hinge_y - length, width, length + 8, width * 0.46, "url(#leverGrad)", "#7a4d16", 2.3)
        + rounded_rect(cx - width / 2 + 3.5, hinge_y - length + 5, width * 0.27, length - 10, width * 0.14, "#fbe0a8", extra='opacity="0.82"')
        + ''.join(
            line(cx - width * 0.26, hinge_y - length + 12 + j * 5.5, cx + width * 0.26, hinge_y - length + 12 + j * 5.5, "#a6651c", 1.8)
            for j in range(4)
        )
        + rounded_rect(cx - width * 0.38, hinge_y - length - 1, width * 0.76, 6.5, 3.2, "#ffcf75", "#7a4d16", 1.2)
    )
    # Soft shadow on the body helps the lifted lever read as standing up.
    shadow = line(cx, hinge_y, tip_x + 3.0, tip_y + 5.0, "#0a1019", width * 0.62, 'opacity="0.28"')
    return f'<g {transform}>{shadow}{inner}</g>'


def make_svg(cfg, closed: bool) -> str:
    n = cfg["ports"]
    w, h = cfg["w"], cfg["h"]
    compact = h < 80
    lip_h = 18.0 if compact else 26.0
    port_y = h - lip_h * 0.58
    port_w, port_h = cfg["port_w"], cfg["port_h"]
    hinge_y = 40.0 if compact else 60.0
    lever_len = 22.0 if compact else 30.0
    lever_w = 15.0 if compact else 22.0
    cover_top = 5.0
    cover_h = h * 0.48
    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}">',
        '<defs>',
        '<linearGradient id="bodyGrad" x1="0" y1="0" x2="0" y2="1">',
        '<stop offset="0" stop-color="#3c4a5c"/><stop offset="0.45" stop-color="#2b3545"/><stop offset="1" stop-color="#1a2331"/>',
        '</linearGradient>',
        '<linearGradient id="coverGrad" x1="0" y1="0" x2="1" y2="1">',
        '<stop offset="0" stop-color="#e8bd6c" stop-opacity="0.36"/><stop offset="0.55" stop-color="#8aa0b8" stop-opacity="0.20"/><stop offset="1" stop-color="#0d1624" stop-opacity="0.35"/>',
        '</linearGradient>',
        '<linearGradient id="leverGrad" x1="0" y1="0" x2="1" y2="0">',
        '<stop offset="0" stop-color="#f3b64e"/><stop offset="0.45" stop-color="#e39a32"/><stop offset="1" stop-color="#b87320"/>',
        '</linearGradient>',
        '<linearGradient id="metalGrad" x1="0" y1="0" x2="0" y2="1">',
        '<stop offset="0" stop-color="#e1e8f0"/><stop offset="0.5" stop-color="#91a0b3"/><stop offset="1" stop-color="#4d5b6d"/>',
        '</linearGradient>',
        '</defs>',
        # Outer polymer shell with bevel and side mounting clips.
        rounded_rect(0.8, 0.8, w - 1.6, h - 1.6, 11 if compact else 14, "url(#bodyGrad)", "#0a1019", 2.2),
        rounded_rect(w * 0.015, 2.2, w * 0.97, h * 0.25, 7, "#4b5a6d", extra='opacity="0.42"'),
        rounded_rect(3.0, h - lip_h - 2.5, w - 6.0, lip_h + 1.5, 7, "#19222f", "#080d14", 1.4),
        # Side mounting ears / clips on real inline connectors.
        rounded_rect(-0.2, h * 0.34, 7, h * 0.30, 3.2, "#202a38", "#080d14", 1.2),
        rounded_rect(w - 6.8, h * 0.34, 7, h * 0.30, 3.2, "#202a38", "#080d14", 1.2),
        # Translucent inspection cover over the copper bus and contact cages.
        rounded_rect(8, cover_top, w - 16, cover_h, 7, "url(#coverGrad)", "#7f93aa", 1.5, 'opacity="0.96"'),
        line(15, h * 0.20, w - 15, h * 0.20, "#d9963f", 3.6),
        line(15, h * 0.20 - 1.2, w - 15, h * 0.20 - 1.2, "#ffe0a1", 1.0, 'opacity="0.75"'),
    ]
    # Vertical contact cages behind every port.
    for i in range(n):
        x = w * (i + 1) / (n + 1)
        cage_y = h * 0.30
        cage_h = port_y - cage_y - 2
        parts.append(rounded_rect(x - port_w * 0.30, cage_y, port_w * 0.60, cage_h, 2.5, "#172230", "#6e8095", 1.0))
        parts.append(line(x - port_w * 0.14, cage_y + 2, x - port_w * 0.14, cage_y + cage_h - 2, "url(#metalGrad)", 2.4))
        parts.append(line(x + port_w * 0.14, cage_y + 2, x + port_w * 0.14, cage_y + cage_h - 2, "url(#metalGrad)", 2.4))

    # Wire-entry mouths at the bottom lip.
    for i in range(n):
        x = w * (i + 1) / (n + 1)
        mouth = rounded_rect(x - port_w / 2, port_y - port_h / 2, port_w, port_h, min(4.0, port_h * 0.36), "#080e17", "#63758b", 1.3)
        parts.append(mouth)
        parts.append(line(x - port_w * 0.30, port_y, x + port_w * 0.30, port_y, "#aab8c9", 1.5, 'opacity="0.85"'))
        # Strip-gauge tick beside each port.
        parts.append(line(x + port_w * 0.72, port_y - port_h * 0.5, x + port_w * 0.72, port_y + port_h * 0.5, "#9ac7e8", 1.1, 'opacity="0.7"'))

    # Hinged orange levers, one per port.
    for i in range(n):
        x = w * (i + 1) / (n + 1)
        if closed:
            parts.append(lever(x, hinge_y, 180.0, lever_len, lever_w, True))
        else:
            # Outward tilt: left ports tilt left, right ports tilt right.
            bias = 0.0 if n == 1 else (i - (n - 1) / 2.0) / ((n - 1) / 2.0)
            angle = 32.0 * bias
            parts.append(lever(x, hinge_y, angle, lever_len, lever_w, False))
        # Pivot pin on top of the lever root.
        parts.append(circle(x, hinge_y, 4.6 if compact else 5.8, "#4b3216", "#e6b35a", 1.2))
        parts.append(circle(x, hinge_y, 2.0 if compact else 2.5, "#d9e2ec"))

    # Test slot and hinge screws (labels/ratings are drawn by Godot on top).
    test_x, test_y = w - (15.0 if compact else 18.0), 9.0
    parts.append(rounded_rect(test_x, test_y, 9.0, 9.0, 2.0, "#0a111b", "#9fc4e6", 1.8))
    parts.append(line(test_x + 4.5, test_y + 2.0, test_x + 4.5, test_y + 7.0, "#cfe4f7", 1.2))
    for sx in [w - 14.0, 14.0]:
        parts.append(circle(sx, h - lip_h * 0.52, 2.8 if compact else 3.6, "#71849a", "#101923", 1.0))
        parts.append(circle(sx, h - lip_h * 0.52, 1.1, "#cfdae7"))

    parts.append("</svg>")
    return "\n".join(parts) + "\n"


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for cfg in CONFIGS:
        for closed, suffix in [(False, "open"), (True, "closed")]:
            path = OUT / f"lever_{cfg['ports']}_{suffix}.svg"
            path.write_text(make_svg(cfg, closed), encoding="utf-8")
            print(f"wrote {path.relative_to(OUT.parents[2])}")


if __name__ == "__main__":
    main()
