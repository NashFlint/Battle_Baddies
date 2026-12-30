"""Draws three HUD styles over the arena renders, at the game's 1152x648 layout.
Usage: python hud_concepts.py <render folder> <output folder>"""
import sys, math, pathlib
R, O = (pathlib.Path(a) for a in sys.argv[1:3])

# icons drawn in a 60x60 box; {c} is the main color
ICON = {
 "basic": '<g fill="{c}"><path d="M10 40C16 24 28 13 46 9 36 19 27 28 22 44Z"/><path d="M22 48C27 34 37 24 52 20 43 29 36 37 33 50Z" opacity=".8"/><path d="M8 28C11 19 18 12 28 8 21 14 16 20 14 29Z" opacity=".6"/></g>',
 "strong": '<path d="M12 45L33 24" stroke="{c}" stroke-width="5.5" stroke-linecap="round"/><rect x="24" y="10" width="26" height="16" rx="3" transform="rotate(45 37 18)" fill="{c}"/><g stroke="{c}" stroke-width="3.5" stroke-linecap="round" opacity=".75"><path d="M50 34v9M42 38l-3 8M55 28h3M30 47v5"/></g>',
 "move": '<g fill="none" stroke="{c}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"><path d="M10 44C14 18 34 10 44 33"/><path d="M33 31l12 5 5-12"/></g><ellipse cx="44" cy="48" rx="11" ry="3.4" fill="{c}" opacity=".65"/><path d="M8 50h12" stroke="{c}" stroke-width="3" stroke-linecap="round" opacity=".65"/>',
}
# neutral bust: a placeholder until a character is designed
BUST = '<g transform="translate({x},{y}) scale({s})"><path d="M-34 44C-32 22-16 16-8 14L-8 6H8L8 14C16 16 32 22 34 44Z" fill="{a}"/><path d="M-20-14C-22-38 22-38 20-14 20 4 8 14 0 14S-20 4-20-14Z" fill="{b}"/><path d="M-23-6C-30-44 30-46 23-6 20-14 17-19 13-22 7-15-9-14-16-20-19-15-21-11-23-6Z" fill="{a}"/></g>'
SX = [443, 531, 619]
KEYS = ["LMB", "RMB", "SPACE"]


def icon(k, x, y, c, s=1.0):
    return f'<g transform="translate({x},{y}) scale({s})">{ICON[k].replace("{c}", c)}</g>'


def bust(x, y, s, a, b):
    return BUST.format(x=x, y=y, s=s, a=a, b=b)


def celestial():
    d = '''<linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffeeb0"/><stop offset=".5" stop-color="#e3b355"/><stop offset="1" stop-color="#b07a35"/></linearGradient>
    <linearGradient id="p" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3d5478"/><stop offset="1" stop-color="#232f4d"/></linearGradient>
    <linearGradient id="h" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#c9f7a4"/><stop offset=".5" stop-color="#84d66a"/><stop offset="1" stop-color="#4fae66"/></linearGradient>
    <radialGradient id="sky" cy=".35"><stop offset="0" stop-color="#bff0ee"/><stop offset="1" stop-color="#4c9fc0"/></radialGradient>
    <filter id="sh" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dx="0" dy="2" stdDeviation="3" flood-color="#14203c" flood-opacity=".55"/></filter>'''
    o = '<g filter="url(#sh)">'
    o += '<circle cx="364" cy="573" r="54" fill="url(#g)"/><circle cx="364" cy="573" r="50" fill="#26345a"/><circle cx="364" cy="573" r="46" fill="url(#sky)"/>'
    o += '<clipPath id="c"><circle cx="364" cy="573" r="46"/></clipPath><g clip-path="url(#c)">' + bust(364, 580, 1.15, "#33466e", "#e9f2f4") + '</g>'
    o += '<circle cx="364" cy="573" r="46" fill="none" stroke="#fff6d8" stroke-width="1.5"/>'
    for a in (0, 90, 180, 270):
        o += f'<path transform="rotate({a} 364 573)" d="M364 512l6 9-6 9-6-9z" fill="{"#6ff0e0" if a == 0 else "url(#g)"}" stroke="#8a5c24" stroke-width=".8"/>'
    for i, k in enumerate(("basic", "strong", "move")):
        x = SX[i]; cx = x + 30
        o += f'<rect x="{x}" y="518" width="60" height="60" rx="16" fill="url(#p)" fill-opacity=".94"/><clipPath id="s{i}"><rect x="{x+2}" y="520" width="56" height="56" rx="14"/></clipPath>'
        if i == 1: o += f'<rect x="{x-4}" y="514" width="68" height="68" rx="20" fill="none" stroke="#7ff7ea" stroke-width="3"/>'
        if i == 2: o += f'<g clip-path="url(#s{i})"><rect x="{x}" y="518" width="60" height="60" fill="#141c33"/><rect x="{x}" y="551" width="60" height="27" fill="#4a6a94"/></g>'
        o += icon(k, x + 6, 524, "#fff4d6" if i != 2 else "#8fa2c4", .8)
        o += f'<rect x="{x}" y="518" width="60" height="60" rx="16" fill="none" stroke="url(#g)" stroke-width="2.5"/>'
        if i == 2: o += f'<text x="{cx}" y="558" font-size="27" font-weight="600" class="t">3</text>'
        w = 40 if i == 2 else 32
        o += f'<rect x="{cx-w/2}" y="571" width="{w}" height="14" rx="7" fill="#fff6e0" stroke="#c8963f"/><text x="{cx}" y="581.5" font-size="9.5" font-weight="700" fill="#4b3a5e" text-anchor="middle">{KEYS[i]}</text>'
    o += '<rect x="443" y="596" width="400" height="28" rx="14" fill="url(#g)"/><rect x="446" y="599" width="394" height="22" rx="11" fill="#1f2a48"/><clipPath id="hb"><rect x="446" y="599" width="394" height="22" rx="11"/></clipPath><g clip-path="url(#hb)"><rect x="446" y="599" width="276" height="22" fill="url(#h)"/><rect x="446" y="601" width="276" height="6" fill="#fff" opacity=".45"/></g>'
    o += '<path d="M843 600l10 10-10 10-10-10z" fill="#6ff0e0" stroke="#b07a35" stroke-width="1.5"/><text x="643" y="615.5" font-size="15" font-weight="600" class="t">70 / 100</text></g>'
    return d, o, "Constantia, Georgia, serif", ("#e3b355", "#1f2a48", "#f0665a", 5)


def street():
    d = '''<pattern id="dots" width="5" height="5" patternUnits="userSpaceOnUse" patternTransform="rotate(35)"><circle cx="2.5" cy="2.5" r="1.25" fill="#fff" opacity=".28"/></pattern>
    <pattern id="hz" width="16" height="16" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><rect width="8" height="16" fill="#ffd21f"/><rect x="8" width="8" height="16" fill="#17151f"/></pattern>'''
    sk = lambda x, y, w, h, e, f, extra="": f'<path d="M{x+e} {y}H{x+w+e}L{x+w-e} {y+h}H{x-e}Z" fill="{f}" {extra}/>'
    o = '<path d="M290 540l40-34 60 4 52 20 420 44 8 42-24 26-420 6-90 8-52-30z" fill="#f0438f" opacity="0"/>'
    o += '<circle cx="364" cy="573" r="58" fill="#fff"/><circle cx="364" cy="573" r="54" fill="url(#hz)"/><circle cx="364" cy="573" r="45" fill="#17151f"/><circle cx="364" cy="573" r="42" fill="#f0438f"/><circle cx="364" cy="573" r="42" fill="url(#dots)"/>'
    o += '<clipPath id="c"><circle cx="364" cy="573" r="42"/></clipPath><g clip-path="url(#c)">' + bust(364, 580, 1.08, "#17151f", "#fff") + '</g>'
    o += '<g transform="rotate(-8 326 621)"><rect x="300" y="610" width="50" height="19" fill="#fff"/><rect x="302" y="612" width="46" height="15" fill="#17151f"/><text x="325" y="624" font-size="12" class="n" fill="#ffd21f">BADDIE</text></g>'
    for i, k in enumerate(("basic", "strong", "move")):
        x = SX[i]; cx = x + 30
        o += sk(x - 4, 514, 68, 68, 6, "#fff" if i != 1 else "#4aeaff") + sk(x, 518, 60, 60, 5, "#17151f")
        if i == 0: o += sk(x + 3, 521, 54, 54, 4.5, "#ffd21f") + sk(x + 3, 521, 54, 54, 4.5, "url(#dots)")
        if i == 1: o += sk(x + 3, 521, 54, 54, 4.5, "#4aeaff") + sk(x + 3, 521, 54, 54, 4.5, "url(#dots)")
        if i == 2: o += f'<clipPath id="k"><path d="M{x+7.5} 521H{x+61.5}L{x+52.5} 575H{x-1.5}Z"/></clipPath><g clip-path="url(#k)"><rect x="{x-6}" y="550" width="80" height="30" fill="#6a6684"/><rect x="{x-6}" y="548" width="80" height="3" fill="#fff"/></g>'
        o += icon(k, x + 6, 523, "#17151f" if i < 2 else "#8f8aa8", .8)
        if i == 2: o += f'<text x="{cx}" y="563" font-size="40" class="n" fill="#fff" stroke="#17151f" stroke-width="7" paint-order="stroke">3</text>'
        w = 42 if i == 2 else 32
        o += f'<g transform="rotate(-4 {cx} 580)">' + sk(cx - w / 2, 572, w, 15, 2, "#17151f", 'stroke="#fff" stroke-width="1.5"') + f'<text x="{cx}" y="584" font-size="12" class="n" fill="#fff">{KEYS[i]}</text></g>'
    o += sk(441, 591, 402, 36, 6, "#fff") + sk(445, 594, 394, 30, 5, "#17151f")
    for j in range(10):
        on = j < 7
        o += sk(450 + j * 38.6, 598, 35, 22, 3.6, "#b6ff3a" if on else "#3a3650") + (sk(450 + j * 38.6, 598, 35, 22, 3.6, "url(#dots)") if on else "")
    o += '<text x="820" y="590" font-size="25" class="n" text-anchor="end" fill="#fff" stroke="#17151f" stroke-width="6" paint-order="stroke">70<tspan font-size="15" fill="#ffd21f"> / 100</tspan></text>'
    return d, o, "Impact, 'Arial Narrow', sans-serif", ("#fff", "#17151f", "#ff3b4e", 0)


def champion():
    d = '''<linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe6a0"/><stop offset=".35" stop-color="#d79b3c"/><stop offset=".7" stop-color="#8f5a24"/><stop offset="1" stop-color="#c68b38"/></linearGradient>
    <linearGradient id="st" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#4b5878"/><stop offset="1" stop-color="#1d2338"/></linearGradient>
    <linearGradient id="h" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8ff06a"/><stop offset=".48" stop-color="#3fbf45"/><stop offset=".5" stop-color="#2f9f3c"/><stop offset="1" stop-color="#1f7a34"/></linearGradient>
    <radialGradient id="pb" cy=".3"><stop offset="0" stop-color="#6fa8f0"/><stop offset="1" stop-color="#1e3676"/></radialGradient>
    <radialGradient id="gem" cx=".4" cy=".3"><stop offset="0" stop-color="#d8f0ff"/><stop offset=".5" stop-color="#4a96ff"/><stop offset="1" stop-color="#1b3fa0"/></radialGradient>
    <filter id="sh" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dx="0" dy="3" stdDeviation="3" flood-color="#000" flood-opacity=".6"/></filter>'''
    o = '<g filter="url(#sh)">'
    o += '<path d="M400 510H700L716 526V584H846L862 594V628L846 640H400Z" fill="url(#st)" stroke="url(#g)" stroke-width="3"/><path d="M408 516H697L710 529V590H843L856 597V625L843 634H408Z" fill="none" stroke="#0d1122" stroke-width="1.5"/>'
    for sx in (-1, 1):  # wings of the portrait frame
        o += f'<g transform="translate(364,573) scale({sx},1)"><path d="M40 -44L66 -58 60 -34 74 -32 60 -12Z" fill="url(#g)" stroke="#4a2c12"/><path d="M42 40L62 56 34 60Z" fill="url(#g)" stroke="#4a2c12"/></g>' if sx < 0 else ''
    o += '<circle cx="364" cy="573" r="60" fill="url(#g)" stroke="#4a2c12" stroke-width="1.5"/><circle cx="364" cy="573" r="51" fill="#12172a"/><circle cx="364" cy="573" r="47" fill="url(#pb)"/><clipPath id="c"><circle cx="364" cy="573" r="47"/></clipPath><g clip-path="url(#c)">' + bust(364, 582, 1.18, "#131a33", "#e8c39c") + '</g>'
    for a in range(0, 360, 45):
        o += f'<circle cx="{364+55.5*math.cos(math.radians(a)):.1f}" cy="{573+55.5*math.sin(math.radians(a)):.1f}" r="2" fill="#4a2c12"/>'
    o += '<path d="M364 503l11 12-11 14-11-14z" fill="url(#gem)" stroke="url(#g)" stroke-width="3"/>'
    for i, k in enumerate(("basic", "strong", "move")):
        x = SX[i]; cx = x + 30
        o += f'<rect x="{x-3}" y="515" width="66" height="66" rx="4" fill="url(#g)" stroke="#3a220e"/><rect x="{x+1}" y="519" width="58" height="58" rx="2" fill="{["#28488f","#8f2f28","#101526"][i]}"/><rect x="{x+1}" y="519" width="58" height="26" fill="#fff" opacity="{.14 if i<2 else 0}"/>'
        if i == 1: o += f'<rect x="{x-6}" y="512" width="72" height="72" rx="6" fill="none" stroke="#ffd35a" stroke-width="3"/><rect x="{x-9}" y="509" width="78" height="78" rx="8" fill="none" stroke="#ffb02e" stroke-width="2" opacity=".5"/>'
        if i == 2: o += f'<rect x="{x+1}" y="551" width="58" height="26" fill="#4c5672"/><rect x="{x+1}" y="550" width="58" height="1.5" fill="#cfe0ff"/>'
        o += icon(k, x + 6, 523, "#fff0c4" if i < 2 else "#7d88a8", .8)
        if i == 2: o += f'<text x="{cx}" y="559" font-size="30" font-weight="700" class="t">3</text>'
        w = 42 if i == 2 else 32
        o += f'<path d="M{cx-w/2} 572H{cx+w/2}L{cx+w/2-4} 586H{cx-w/2+4}Z" fill="#12172a" stroke="url(#g)" stroke-width="1.5"/><text x="{cx}" y="582.5" font-size="9.5" font-weight="700" fill="#ffe6a0" text-anchor="middle">{KEYS[i]}</text>'
    o += '<rect x="440" y="595" width="406" height="32" fill="url(#g)" stroke="#3a220e"/><rect x="444" y="599" width="398" height="24" fill="#0e1220"/><rect x="444" y="599" width="279" height="24" fill="url(#h)"/>'
    for j in range(1, 10):
        o += f'<rect x="{444+j*39.8:.1f}" y="599" width="{2 if j==5 else 1.2}" height="{24 if j==5 else 13}" fill="#0e1220" opacity=".75"/>'
    o += '<text x="643" y="617" font-size="16" font-weight="700" class="t">70 / 100</text></g>'
    return d, o, "'Palatino Linotype', 'Book Antiqua', serif", ("#d79b3c", "#0e1220", "#d8392f", 1)


def project(x, y, z):  # enemy head in the render, same camera as the game
    p = math.radians(65); dx, dy, dz = x + 3.5, y - 6.0, z - 1.0
    up = dy * math.sin(p) + dz * math.cos(p); depth = 18 + dy * math.cos(p) - dz * math.sin(p)
    f = 324 / math.tan(math.radians(22.5))
    return 576 + dx / depth * f, 324 - up / depth * f


def enemy_bar(c):
    x, y = project(1.8, 8.4, 2.6)
    return f'<rect x="{x-52:.0f}" y="{y-7:.0f}" width="104" height="14" rx="{c[3]+1}" fill="{c[0]}"/><rect x="{x-50:.0f}" y="{y-5:.0f}" width="100" height="10" rx="{c[3]}" fill="{c[1]}"/><rect x="{x-50:.0f}" y="{y-5:.0f}" width="68" height="10" rx="{c[3]}" fill="{c[2]}"/>'


def svg(d, body, font, view, w, h):
    css = f'<style>text{{font-family:{font}}}.t{{fill:#fff;stroke:#10162a;stroke-width:4px;paint-order:stroke;text-anchor:middle}}.n{{text-anchor:middle}}</style>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}" width="{w}" height="{h}"><defs>{d}</defs>{css}{body}</svg>'


PAGE = '<!doctype html><meta charset="utf-8"><style>*{margin:0;padding:0}body{width:1920px;height:1080px;overflow:hidden;position:relative;background:#6d7180}svg,img{position:absolute;display:block}</style>'
for name, arena, fn in (("4_moonlit_hall", "moonhall", celestial), ("1_celestial", "sanctum", celestial), ("2_street", "neon", street), ("3_champion", "coliseum", champion)):
    d, o, font, bar = fn()
    (O / f"mock_{name}.html").write_text(PAGE + f'<img src="{arena}_game.png" width="1920" height="1080">' + svg(d, enemy_bar(bar) + o, font, "0 0 1152 648", 1920, 1080), encoding="utf-8")
    (O / f"hud_{name}.html").write_text(PAGE + svg(d, o, font, "280 490 600 337.5", 1920, 1080), encoding="utf-8")
