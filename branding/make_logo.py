"""Генерує SVG-лого Twist: іконку апки, словесний знак і template-іконку для menu bar."""
import math
from pathlib import Path

OUT = Path(__file__).parent
GREEN, GREEN2, TOP, BOT = "#09873A", "#1F804D", "#0E392F", "#071F17"


def cap_path(cx, cy, r, crimps=21, depth=0.075):
    """Контур кришечки з зубцями: синусоїдальний край."""
    pts = []
    for i in range(crimps * 12):
        a = 2 * math.pi * i / (crimps * 12)
        rr = r * (1 - depth * (0.5 + 0.5 * math.cos(crimps * a)))
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    return "M" + " L".join(f"{x:.2f},{y:.2f}" for x, y in pts) + " Z"


def twist_arrow(cx, cy, r, w, start=-60, sweep=280):
    """Дуга-стрілка обертання (за годинниковою) з наконечником."""
    a0, a1 = math.radians(start), math.radians(start + sweep)
    x0, y0 = cx + r * math.cos(a0), cy + r * math.sin(a0)
    x1, y1 = cx + r * math.cos(a1), cy + r * math.sin(a1)
    arc = f'<path d="M{x0:.2f},{y0:.2f} A{r},{r} 0 1 1 {x1:.2f},{y1:.2f}" fill="none" stroke="{{c}}" stroke-width="{w}" stroke-linecap="round"/>'
    # наконечник: трикутник по дотичній у кінці дуги
    t = (-math.sin(a1), math.cos(a1))  # напрям руху
    n = (math.cos(a1), math.sin(a1))   # нормаль
    L, H = w * 1.6, w * 1.35
    tip = (x1 + t[0] * L, y1 + t[1] * L)
    b1 = (x1 + n[0] * H, y1 + n[1] * H)
    b2 = (x1 - n[0] * H, y1 - n[1] * H)
    head = f'<path d="M{tip[0]:.2f},{tip[1]:.2f} L{b1[0]:.2f},{b1[1]:.2f} L{b2[0]:.2f},{b2[1]:.2f} Z" fill="{{c}}" stroke="{{c}}" stroke-width="{w*0.35:.1f}" stroke-linejoin="round"/>'
    return arc + head


def app_icon():
    s = 1024
    cap = cap_path(512, 500, 330)
    arrow = twist_arrow(512, 500, 175, 58).replace("{c}", GREEN)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {s} {s}" width="{s}" height="{s}">
  <defs>
    <radialGradient id="bg" cx="50%" cy="35%" r="75%">
      <stop offset="0" stop-color="{GREEN2}"/><stop offset=".55" stop-color="{TOP}"/><stop offset="1" stop-color="{BOT}"/>
    </radialGradient>
    <linearGradient id="metal" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#ffffff"/><stop offset=".6" stop-color="#E4ECE7"/><stop offset="1" stop-color="#B9C7BF"/>
    </linearGradient>
    <filter id="sh" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="22" stdDeviation="24" flood-color="#000" flood-opacity=".45"/></filter>
  </defs>
  <rect x="100" y="100" width="824" height="824" rx="185" fill="url(#bg)"/>
  <ellipse cx="512" cy="852" rx="250" ry="34" fill="#000" opacity=".28"/>
  <path d="{cap}" fill="url(#metal)" filter="url(#sh)"/>
  <circle cx="512" cy="500" r="262" fill="none" stroke="#ffffff" stroke-opacity=".7" stroke-width="6"/>
  {arrow}
</svg>'''


LOGO_GREEN = "#01672C"  # зелений логотипу Żabka (семпл з референсу)


def smile_arrow(x0, x1, y, sag, w, color):
    """Дуга-«усмішка» під словом, що закінчується стрілкою обертання (справа)."""
    cx = (x0 + x1) / 2
    cy = y + sag * 2  # контрольна точка квадратичної кривої
    # дотична в кінці: (x1 - cx, y - cy)
    tx, ty = x1 - cx, y - cy
    ln = math.hypot(tx, ty)
    tx, ty = tx / ln, ty / ln
    nx, ny = -ty, tx
    # укорочуємо лінію, щоб наконечник сів на її кінець
    L, H = w * 1.5, w * 1.25
    ex, ey = x1 - tx * L * 0.2, y - ty * L * 0.2
    tip = (ex + tx * L, ey + ty * L)
    b1 = (ex + nx * H, ey + ny * H)
    b2 = (ex - nx * H, ey - ny * H)
    return (f'<path d="M{x0},{y} Q{cx},{cy} {ex:.1f},{ey:.1f}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linecap="butt"/>'
            f'<path d="M{tip[0]:.1f},{tip[1]:.1f} L{b1[0]:.1f},{b1[1]:.1f} L{b2[0]:.1f},{b2[1]:.1f} Z" fill="{color}"/>')


def wordmark(dark_bg=True):
    """«twist» у дусі логотипу Żabka: малі жирні літери з рівними зрізами,
    крапка над «i» — кришечка, під словом — усмішка-стрілка обертання."""
    fg = "#ffffff" if dark_bg else LOGO_GREEN
    font = 'font-family="SF Pro Display, -apple-system, system-ui, sans-serif" font-weight="900" font-size="190"'
    X, base = 262, 210        # центр «ı» і базова лінія (заміри SF Pro Heavy: «tw»≈231, «ı»≈49, «st»≈176)
    dot = cap_path(X, 74, 27, crimps=13, depth=0.13)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 520 330" width="520" height="330">
  <g fill="{fg}" {font}>
    <text x="{X - 27}" y="{base}" text-anchor="end">tw</text>
    <text x="{X}" y="{base}" text-anchor="middle">ı</text>
    <text x="{X + 27}" y="{base}" text-anchor="start">st</text>
  </g>
  <path d="{dot}" fill="{fg}"/>
  {smile_arrow(80, 440, 250, 28, 26, fg)}
</svg>'''


def menubar_template():
    cap = cap_path(11, 11, 9.5, crimps=13, depth=0.12)
    arrow = twist_arrow(11, 11, 4.4, 2.1).replace("{c}", "#000")  # чорне в масці = виріз
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 22 22" width="22" height="22">
  <mask id="m"><rect width="22" height="22" fill="#fff"/>{arrow}</mask>
  <path d="{cap}" fill="#000" mask="url(#m)"/>
</svg>'''


(OUT / "twist-icon.svg").write_text(app_icon())
(OUT / "twist-wordmark-dark.svg").write_text(wordmark(True))
(OUT / "twist-wordmark-light.svg").write_text(wordmark(False))
(OUT / "twist-menubar.svg").write_text(menubar_template())

assert "NaN" not in app_icon() and cap_path(0, 0, 10).count("L") == 21 * 12 - 1
print("ok:", *sorted(p.name for p in OUT.glob("*.svg")))
