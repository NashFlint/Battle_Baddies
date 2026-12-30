"""Writes the Celestial HUD pieces as HTML pages, which a browser then turns into PNGs.
Usage: python build_hud_textures.py <work folder>   Prints: name width height"""
import sys, pathlib
OUT = pathlib.Path(sys.argv[1]); K = 4  # pixels per HUD unit
DEFS = '''<linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffeeb0"/><stop offset=".5" stop-color="#e3b355"/><stop offset="1" stop-color="#b07a35"/></linearGradient>
<linearGradient id="p" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3d5478"/><stop offset="1" stop-color="#232f4d"/></linearGradient>
<linearGradient id="h" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#c9f7a4"/><stop offset=".5" stop-color="#84d66a"/><stop offset="1" stop-color="#4fae66"/></linearGradient>
<filter id="sh" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dx="0" dy="1.5" stdDeviation="2" flood-color="#0c1430" flood-opacity=".6"/></filter>'''
C = "#fff4d6"
gems = "".join(f'<path transform="rotate({a} 64 64)" d="M64 3l6 9-6 9-6-9z" fill="{"#6ff0e0" if a == 0 else "url(#g)"}" stroke="#8a5c24" stroke-width=".8"/>' for a in (0, 90, 180, 270))
P = {
 "portrait_frame": (128, 128, f'<g filter="url(#sh)"><circle cx="64" cy="64" r="50" fill="none" stroke="#26345a" stroke-width="8"/><circle cx="64" cy="64" r="52" fill="none" stroke="url(#g)" stroke-width="4"/><circle cx="64" cy="64" r="46" fill="none" stroke="#fff6d8" stroke-width="1.5"/>{gems}</g>'),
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
 "icon_pistols": (60, 60, f'<g fill="{C}"><path d="M8 12h33l3 3v6H25l-2 4h-4l-4 13H6l4-15c-3-2-3-7-2-11z"/><path d="M20 30h31l3 3v6H36l-2 4h-4l-3 10h-9l3-12c-3-2-2-7-1-11z" opacity=".75"/></g>'),
 "icon_heavy_shot": (60, 60, f'<path d="M30 20h12c7 0 12 5 13 10-1 5-6 10-13 10H30z" fill="{C}"/><path d="M26 20v20" stroke="{C}" stroke-width="4"/><g stroke="{C}" stroke-width="3.5" stroke-linecap="round" opacity=".75"><path d="M20 22H8M20 30H4M20 38H8"/></g>'),
 "icon_dash": (60, 60, f'<g fill="none" stroke="{C}" stroke-width="5.5" stroke-linecap="round" stroke-linejoin="round"><path d="M27 15l15 15-15 15"/><path d="M40 15l14 15-14 15" opacity=".7"/></g><g stroke="{C}" stroke-width="3.5" stroke-linecap="round" opacity=".7"><path d="M8 21h13M5 30h21M8 39h13"/></g>'),
 "reticle": (64, 64, '<g fill="none"><circle cx="32" cy="32" r="18" stroke="#1a2442" stroke-width="7.5"/><circle cx="32" cy="32" r="18" stroke="url(#g)" stroke-width="3.6"/><circle cx="32" cy="32" r="15.6" stroke="#fff6d8" stroke-width="1"/></g>'
  + "".join(f'<path transform="rotate({a} 32 32)" d="M32 3l5.5 11-5.5 11-5.5-11z" fill="#6ff0e0" stroke="#1a2442" stroke-width="2"/>' for a in (0, 90, 180, 270))
  + '<path d="M32 27.5l4.5 4.5-4.5 4.5-4.5-4.5z" fill="#6ff0e0" stroke="#1a2442" stroke-width="2"/>'),
}
for name, (w, h, body) in P.items():
    (OUT / f"ui_{name}.html").write_text(f'<!doctype html><style>*{{margin:0}}body{{background:transparent;overflow:hidden}}svg{{display:block}}</style><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w*K}" height="{h*K}"><defs>{DEFS}</defs>{body}</svg>', encoding="utf-8")
    print(name, w * K, h * K)
