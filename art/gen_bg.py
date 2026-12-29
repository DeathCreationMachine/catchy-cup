#!/usr/bin/env python3
import os, io, json, math, random, sys
sys.path.insert(0, os.path.dirname(__file__))
import cairosvg
from PIL import Image
from gen_art import XC, PREV, svgdoc, cup_group, face_svg, hand_back, hand_front, ITEMS, star, OL
W, H = 1290, 2796

def cloud(x, y, s, col="#FFFFFF", op=1.0):
    return f'<g opacity="{op}" fill="{col}"><ellipse cx="{x}" cy="{y}" rx="{120*s}" ry="{60*s}"/><circle cx="{x-60*s}" cy="{y-20*s}" r="{55*s}"/><circle cx="{x+30*s}" cy="{y-50*s}" r="{75*s}"/><circle cx="{x+95*s}" cy="{y-5*s}" r="{50*s}"/></g>'

def hills(cols, base, amp, seed):
    r = random.Random(seed); out = []
    for i, col in enumerate(cols):
        y0 = base + i*150
        d = f"M0,{y0} "
        for k in range(7):
            x1 = k*W/6; x2 = (k+1)*W/6
            d += f"Q{(x1+x2)/2:.0f},{y0 - amp*r.uniform(0.4,1.2):.0f} {x2:.0f},{y0 + r.uniform(-40,40):.0f} "
        d += f"L{W},{H} L0,{H} Z"
        out.append(f'<path d="{d}" fill="{col}"/>')
    return "".join(out)

def flowers(seed, y0, cols):
    r = random.Random(seed); g = []
    for _ in range(40):
        x, y = r.uniform(30, W-30), r.uniform(y0, H-40); c = r.choice(cols); s = r.uniform(10, 18)
        g.append("".join(f'<circle cx="{x+s*math.cos(k*1.2566):.0f}" cy="{y+s*math.sin(k*1.2566):.0f}" r="{s*0.7:.0f}" fill="{c}" opacity=".85"/>' for k in range(5)) + f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{s*0.6:.0f}" fill="#FFE27A"/>')
    return "".join(g)

def stars(seed, n, y1):
    r = random.Random(seed)
    return "".join(f'<circle cx="{r.uniform(0,W):.0f}" cy="{r.uniform(0,y1):.0f}" r="{r.choice([2,3,4,5])}" fill="#fff" opacity="{r.uniform(.4,1):.2f}"/>' for _ in range(n))

def grad(id, stops):
    s = "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops)
    return f'<linearGradient id="{id}" x1="0" y1="0" x2="0" y2="1">{s}</linearGradient>'

BG = {}
BG["sunny"] = (grad("g", [(0,"#6CC8FF"),(0.55,"#BDE9FF"),(1,"#E9F9FF")]),
  '<rect width="1290" height="2796" fill="url(#g)"/><circle cx="1040" cy="380" r="150" fill="#FFF3A0"/><circle cx="1040" cy="380" r="210" fill="#FFF3A0" opacity=".3"/>'
  + cloud(260, 520, 1.6) + cloud(900, 900, 1.2, op=.9) + cloud(380, 1350, 1.0, op=.8) + cloud(1050, 1700, 0.9, op=.7)
  + hills(["#B7EB8F", "#8FD86B", "#6CC453"], 2150, 160, 3) + flowers(4, 2350, ["#FF8FB0", "#FFFFFF", "#B39DFF"]))
BG["sunset"] = (grad("g", [(0,"#FF9AA8"),(0.45,"#FFC3A0"),(0.8,"#FFE2B8"),(1,"#FFF1D6")]),
  '<rect width="1290" height="2796" fill="url(#g)"/><circle cx="640" cy="1900" r="320" fill="#FFE07A" opacity=".85"/>'
  + cloud(240, 600, 1.5, "#FFE4F1") + cloud(1000, 1000, 1.3, "#FFD6EA") + cloud(420, 1450, 1.0, "#FFF0F6", .9)
  + hills(["#F7A6C8", "#E58BB7", "#C873A8"], 2100, 150, 7)
  + "".join(f'<g><rect x="{x-8}" y="{y}" width="16" height="170" fill="#FFF4E6"/><circle cx="{x}" cy="{y}" r="58" fill="{c}"/><path d="M{x-40},{y} a40,40 0 0,1 80,0" stroke="#fff" stroke-width="10" fill="none" opacity=".6"/></g>' for x, y, c in [(180,2110,"#FF7EB6"),(1110,2160,"#8FD3FF"),(640,2260,"#FFD84D")]))
BG["ocean"] = (grad("g", [(0,"#58D6E8"),(0.5,"#A8F0F5"),(1,"#E4FCFF")]),
  '<rect width="1290" height="2796" fill="url(#g)"/><circle cx="260" cy="420" r="120" fill="#FFF8C4"/>'
  + cloud(900, 600, 1.4) + cloud(300, 1100, 1.1, op=.85)
  + '<path d="M0,1950 Q320,1900 640,1950 T1290,1950 L1290,2796 L0,2796 Z" fill="#3FB7D9"/><path d="M0,2120 Q320,2060 640,2120 T1290,2120 L1290,2796 L0,2796 Z" fill="#2E9FC7"/><path d="M0,2360 Q320,2300 640,2360 T1290,2360 L1290,2796 L0,2796 Z" fill="#F7E2A8"/>'
  + "".join(f'<path d="M{x},{y} q30,-24 60,0 t60,0" stroke="#fff" stroke-width="10" fill="none" opacity=".6" stroke-linecap="round"/>' for x, y in [(120,2010),(700,1990),(980,2190),(300,2200)])
  + '<g transform="translate(900 1880)"><path d="M0,40 L160,40 L130,80 L30,80 Z" fill="#FF7A6B"/><path d="M80,40 L80,-120 L150,30 Z" fill="#fff"/></g>')
BG["night"] = (grad("g", [(0,"#1B1446"),(0.6,"#3A2A7A"),(1,"#6A4BA8")]),
  '<rect width="1290" height="2796" fill="url(#g)"/>' + stars(11, 160, 2000) + '<circle cx="980" cy="460" r="140" fill="#FFF4C2"/><circle cx="1040" cy="420" r="120" fill="#2A1F5E"/>'
  + cloud(300, 900, 1.3, "#5B4BA3", .7) + cloud(1000, 1400, 1.0, "#5B4BA3", .6)
  + hills(["#4B3A8F", "#3A2D73", "#2B2259"], 2150, 150, 12) + "".join(star(x, y, 10, "#FFE27A") for x, y in [(200,2300),(900,2400),(560,2550),(1150,2600)]))
BG["sakura"] = (grad("g", [(0,"#FFD6E5"),(0.6,"#FFEAF1"),(1,"#FFF7FA")]),
  '<rect width="1290" height="2796" fill="url(#g)"/>' + cloud(950, 700, 1.3) + cloud(300, 1250, 1.0, op=.85)
  + '<path d="M-20,260 Q300,330 520,250 Q700,190 900,240" stroke="#8A5A4A" stroke-width="34" fill="none" stroke-linecap="round"/><path d="M420,270 Q470,400 430,520" stroke="#8A5A4A" stroke-width="20" fill="none" stroke-linecap="round"/>'
  + "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}" opacity=".9"/>' for x, y, r, c in [(80,230,90,"#FFB3CC"),(260,300,110,"#FF9EBE"),(470,240,100,"#FFC2D6"),(700,220,90,"#FFB3CC"),(880,250,80,"#FF9EBE"),(440,500,80,"#FFC2D6")])
  + hills(["#C7EBB0", "#A8DE8E", "#8CCB74"], 2200, 120, 21) + "".join(f'<ellipse cx="{random.Random(i).uniform(0,1290):.0f}" cy="{random.Random(i+99).uniform(400,2700):.0f}" rx="12" ry="8" fill="#FF9EBE" opacity=".7" transform="rotate({i*37} 0 0)"/>' for i in range(0)))
BG["snow"] = (grad("g", [(0,"#9ED4FF"),(0.6,"#D6EEFF"),(1,"#F4FAFF")]),
  '<rect width="1290" height="2796" fill="url(#g)"/>' + cloud(280, 600, 1.5) + cloud(980, 1050, 1.2)
  + hills(["#FFFFFF", "#EEF6FF", "#DDEBFA"], 2150, 140, 31)
  + "".join(f'<g transform="translate({x} {y})"><path d="M0,-150 L80,0 L-80,0 Z" fill="#5FB87A"/><path d="M0,-100 L95,60 L-95,60 Z" fill="#4FA86A"/><path d="M-40,-60 Q0,-40 40,-70" stroke="#fff" stroke-width="12" fill="none"/><rect x="-14" y="60" width="28" height="40" fill="#8A5A4A"/></g>' for x, y in [(170,2140),(1120,2190)])
  + "".join(f'<circle cx="{random.Random(i).uniform(0,1290):.0f}" cy="{random.Random(i+7).uniform(0,2700):.0f}" r="{random.Random(i+3).choice([5,7,9])}" fill="#fff" opacity=".85"/>' for i in range(120)))

def main():
    for k, (defs, body) in BG.items():
        png = cairosvg.svg2png(bytestring=svgdoc(W, H, body, defs).encode(), output_width=W, output_height=H)
        im = Image.open(io.BytesIO(png)).convert("RGB")
        d = f"{XC}/bg_{k}.imageset"; os.makedirs(d, exist_ok=True)
        im.save(f"{d}/bg_{k}.jpg", quality=86, optimize=True)
        json.dump({"images": [{"idiom": "universal", "filename": f"bg_{k}.jpg"}], "info": {"author": "xcode", "version": 1}}, open(f"{d}/Contents.json", "w"))
        im.resize((258, 559)).save(f"{PREV}/bg_{k}_thumb.png")
    # logo
    logo_defs = '<linearGradient id="lg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFE45C"/><stop offset=".55" stop-color="#FFB020"/><stop offset="1" stop-color="#FF7A1A"/></linearGradient>'
    t = 'x="600" y="250" text-anchor="middle" font-family="Lilita One" font-size="230"'
    logo = f'<text {t} fill="{OL}" stroke="{OL}" stroke-width="44" stroke-linejoin="round" transform="translate(0 10)">Catchy Cup</text><text {t} fill="#fff" stroke="#fff" stroke-width="28" stroke-linejoin="round">Catchy Cup</text><text {t} fill="url(#lg)" stroke="{OL}" stroke-width="9" stroke-linejoin="round">Catchy Cup</text><text {t} fill="none" stroke="#fff" stroke-width="3" opacity=".5" transform="translate(-3 -4)">Catchy Cup</text>'
    logo += star(1110, 70, 34, "#FFFFFF") + star(80, 300, 24, "#FFF27A")
    from gen_art import imageset
    imageset("logo", svgdoc(1200, 360, logo, logo_defs), 1200, 360, shadow=True)
    # app icon 1024 (no alpha)
    defs, body = cup_group("classic")
    icon_defs = defs + '<radialGradient id="ib" cx=".5" cy=".35" r=".8"><stop offset="0" stop-color="#9EE3FF"/><stop offset=".7" stop-color="#4DB8FF"/><stop offset="1" stop-color="#2E8FE8"/></radialGradient>'
    gold = ITEMS["item_gold"].replace('id="b"', 'id="gb"').replace("url(#b)", "url(#gb)")
    icon = (f'<rect width="1024" height="1024" fill="url(#ib)"/>' + "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff" opacity=".18"/>' for x, y, r in [(160,190,120),(900,260,90),(870,900,160)])
        + f'<g transform="translate(120 290) scale(3.0)">{body}{face_svg("happy")}</g>'
        + f'<g transform="translate(380 20) scale(2.6)">{gold}</g>'
        + star(250, 210, 40, "#FFF6B0") + star(800, 190, 30, "#FFFFFF") + star(860, 560, 22, "#FFF6B0"))
    png = cairosvg.svg2png(bytestring=svgdoc(1024, 1024, icon, icon_defs).encode(), output_width=1024, output_height=1024)
    im = Image.open(io.BytesIO(png)).convert("RGB")
    d = f"{XC}/AppIcon.appiconset"; os.makedirs(d, exist_ok=True)
    im.save(f"{d}/icon-1024.png")
    json.dump({"images": [{"idiom": "universal", "platform": "ios", "size": "1024x1024", "filename": "icon-1024.png"}], "info": {"author": "xcode", "version": 1}}, open(f"{d}/Contents.json", "w"))
    im.save(f"{PREV}/icon.png")
    # launch color + accent
    for name, rgb in (("LaunchBackground", (0.42, 0.78, 1.0)), ("AccentColor", (1.0, 0.55, 0.12))):
        d = f"{XC}/{name}.colorset"; os.makedirs(d, exist_ok=True)
        json.dump({"colors": [{"idiom": "universal", "color": {"color-space": "srgb", "components": {"red": f"{rgb[0]:.3f}", "green": f"{rgb[1]:.3f}", "blue": f"{rgb[2]:.3f}", "alpha": "1.000"}}}], "info": {"author": "xcode", "version": 1}}, open(f"{d}/Contents.json", "w"))
    json.dump({"info": {"author": "xcode", "version": 1}}, open(f"{XC}/Contents.json", "w"))
    # preview
    sheet = Image.new("RGB", (258*6 + 300, 600), (255, 255, 255))
    for i, k in enumerate(BG): sheet.paste(Image.open(f"{PREV}/bg_{k}_thumb.png"), (i*258, 0))
    sheet.paste(im.resize((300, 300)), (258*6, 0))
    lg = Image.open(f"{XC}/logo.imageset/logo@2x.png").resize((300, 90))
    sheet.paste(lg, (258*6, 320), lg)
    sheet.save(f"{PREV}/bgsheet.png"); print("ok")

main()
