"""Writes the Celestial HUD pieces as HTML pages, which a browser then turns into PNGs.
Usage: python build_hud_textures.py <work folder>   Prints: name width height"""
import sys, pathlib
OUT = pathlib.Path(sys.argv[1]); K = 4  # pixels per HUD unit
DEFS = '''<linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffeeb0"/><stop offset=".5" stop-color="#e3b355"/><stop offset="1" stop-color="#b07a35"/></linearGradient>
<linearGradient id="p" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3d5478"/><stop offset="1" stop-color="#232f4d"/></linearGradient>
<linearGradient id="h" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#c9f7a4"/><stop offset=".5" stop-color="#84d66a"/><stop offset="1" stop-color="#4fae66"/></linearGradient>
<radialGradient id="sky" cy=".35"><stop offset="0" stop-color="#bff0ee"/><stop offset="1" stop-color="#4c9fc0"/></radialGradient>
<filter id="sh" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dx="0" dy="1.5" stdDeviation="2" flood-color="#0c1430" flood-opacity=".6"/></filter>'''
BUST = '<path d="M-34 44C-32 22-16 16-8 14L-8 6H8L8 14C16 16 32 22 34 44Z" fill="#33466e"/><path d="M-20-14C-22-38 22-38 20-14 20 4 8 14 0 14S-20 4-20-14Z" fill="#e9f2f4"/><path d="M-23-6C-30-44 30-46 23-6 20-14 17-19 13-22 7-15-9-14-16-20-19-15-21-11-23-6Z" fill="#33466e"/>'
C = "#fff4d6"
gems = "".join(f'<path transform="rotate({a} 64 64)" d="M64 3l6 9-6 9-6-9z" fill="{"#6ff0e0" if a == 0 else "url(#g)"}" stroke="#8a5c24" stroke-width=".8"/>' for a in (0, 90, 180, 270))
P = {
 "portrait_frame": (128, 128, f'<g filter="url(#sh)"><circle cx="64" cy="64" r="50" fill="none" stroke="#26345a" stroke-width="8"/><circle cx="64" cy="64" r="52" fill="none" stroke="url(#g)" stroke-width="4"/><circle cx="64" cy="64" r="46" fill="none" stroke="#fff6d8" stroke-width="1.5"/>{gems}</g>'),
 "portrait_placeholder": (94, 94, f'<clipPath id="c"><circle cx="47" cy="47" r="47"/></clipPath><g clip-path="url(#c)"><circle cx="47" cy="47" r="47" fill="url(#sky)"/><g transform="translate(47,54) scale(1.15)">{BUST}</g></g>'),
 "slot_ready": (60, 60, '<rect width="60" height="60" rx="16" fill="url(#p)"/>'),
 "slot_empty": (60, 60, '<rect width="60" height="60" rx="16" fill="#141c33"/>'),
 "slot_cooling": (60, 60, '<rect width="60" height="60" rx="16" fill="#4a6a94"/>'),
 "slot_frame": (76, 76, '<g filter="url(#sh)"><rect x="8" y="8" width="60" height="60" rx="16" fill="none" stroke="url(#g)" stroke-width="2.5"/></g>'),
 "slot_active": (76, 76, '<rect x="4" y="4" width="68" height="68" rx="20" fill="none" stroke="#7ff7ea" stroke-width="3"/>'),
 "health_empty": (424, 40, '<g filter="url(#sh)"><rect x="6" y="6" width="400" height="28" rx="14" fill="url(#g)"/><rect x="9" y="9" width="394" height="22" rx="11" fill="#1f2a48"/></g>'),
 "health_fill": (394, 22, '<clipPath id="c"><rect width="394" height="22" rx="11"/></clipPath><g clip-path="url(#c)"><rect width="394" height="22" fill="url(#h)"/><rect y="2" width="394" height="6" fill="#fff" opacity=".45"/></g>'),
 "health_gem": (24, 24, '<path d="M12 1.5l10.5 10.5-10.5 10.5-10.5-10.5z" fill="#6ff0e0" stroke="#b07a35" stroke-width="1.5"/>'),
 "icon_basic": (60, 60, f'<g fill="{C}"><path d="M10 40C16 24 28 13 46 9 36 19 27 28 22 44Z"/><path d="M22 48C27 34 37 24 52 20 43 29 36 37 33 50Z" opacity=".8"/><path d="M8 28C11 19 18 12 28 8 21 14 16 20 14 29Z" opacity=".6"/></g>'),
 "icon_strong": (60, 60, f'<path d="M12 45L33 24" stroke="{C}" stroke-width="5.5" stroke-linecap="round"/><rect x="24" y="10" width="26" height="16" rx="3" transform="rotate(45 37 18)" fill="{C}"/><g stroke="{C}" stroke-width="3.5" stroke-linecap="round" opacity=".75"><path d="M50 34v9M42 38l-3 8M55 28h3M30 47v5"/></g>'),
 "icon_movement": (60, 60, f'<g fill="none" stroke="{C}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"><path d="M10 44C14 18 34 10 44 33"/><path d="M33 31l12 5 5-12"/></g><ellipse cx="44" cy="48" rx="11" ry="3.4" fill="{C}" opacity=".65"/><path d="M8 50h12" stroke="{C}" stroke-width="3" stroke-linecap="round" opacity=".65"/>'),
}
for name, (w, h, body) in P.items():
    (OUT / f"ui_{name}.html").write_text(f'<!doctype html><style>*{{margin:0}}body{{background:transparent;overflow:hidden}}svg{{display:block}}</style><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w*K}" height="{h*K}"><defs>{DEFS}</defs>{body}</svg>', encoding="utf-8")
    print(name, w * K, h * K)
