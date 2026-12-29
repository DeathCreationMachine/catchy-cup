#!/usr/bin/env python3
"""Catchy Cup art generator: original vector art (SVG) rendered to PNG @2x/@3x asset-catalog imagesets."""
import os, io, json, math, random
import cairosvg
from PIL import Image, ImageFilter

REPO = "/workspace/catchy-cup-repo"
XC = f"{REPO}/App/Assets.xcassets"
PREV = "/workspace/catchy-cup-work/art"
os.makedirs(XC, exist_ok=True); os.makedirs(PREV, exist_ok=True)
OL = "#4A2E2A"   # global outline (warm dark cocoa)

def render(svg, w, h, scale, shadow=True):
    png = cairosvg.svg2png(bytestring=svg.encode(), output_width=int(w*scale), output_height=int(h*scale))
    im = Image.open(io.BytesIO(png)).convert("RGBA")
    if shadow:
        a = im.split()[3]
        sh = Image.new("RGBA", im.size, (60, 30, 40, 0))
        sa = a.point(lambda v: int(v*0.28))
        sh.putalpha(sa)
        sh = sh.filter(ImageFilter.GaussianBlur(3.2*scale))
        base = Image.new("RGBA", im.size, (0,0,0,0))
        base.alpha_composite(sh, (0, int(4*scale)))
        base.alpha_composite(im)
        im = base
    return im

def imageset(name, svg, w, h, shadow=True, scales=(2,3)):
    d = f"{XC}/{name}.imageset"; os.makedirs(d, exist_ok=True)
    imgs = []
    for s in scales:
        im = render(svg, w, h, s, shadow)
        fn = f"{name}@{s}x.png"; im.save(f"{d}/{fn}", optimize=True)
        imgs.append({"idiom": "universal", "filename": fn, "scale": f"{s}x"})
    imgs.insert(0, {"idiom": "universal", "scale": "1x"})
    json.dump({"images": imgs, "info": {"author": "xcode", "version": 1}}, open(f"{d}/Contents.json", "w"), indent=1)
    return im

def svgdoc(w, h, body, defs=""):
    return f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{defs}</defs>{body}</svg>'

# ---------------------------------------------------------------- cups (260x260 frame, rim centre 130,64)
BODY = "M42,64 C44,124 50,192 68,214 Q76,224 94,224 L166,224 Q184,224 192,214 C210,192 216,124 218,64 A88,20 0 0,1 42,64 Z"
CUPS = {
 # id: (light, mid, dark, rim, drink, pattern)
 "classic":   ("#FFF8E6","#F7E6C2","#DDBF8E","#FFFDF4","#8A5634","steam"),
 "strawberry":("#FFE0E8","#FFB3C7","#E9809E","#FFF1F5","#FF8FB0","seeds"),
 "chocolate": ("#D9A577","#B07848","#7D4C2A","#F3DCC5","#5A2E18","drip"),
 "matcha":    ("#E6F6D2","#C2E3A0","#8DBF66","#F6FCEE","#79B04F","leaf"),
 "blueberry": ("#E1E7FF","#B9C7FF","#8496E6","#F2F5FF","#5F67CF","berries"),
 "lemon":     ("#FFF9C8","#FFEA7A","#EBC535","#FFFDE8","#FFD93B","lemon"),
 "watermelon":("#FFB3B6","#FF7D86","#DC4E5C","#E9FFE0","#FF5A6A","melon"),
 "bubblegum": ("#FFF0F8","#FFD0EA","#F29BC9","#FFFFFF","#FF9BD2","stripes"),
 "ocean":     ("#D2F5FF","#94E0F6","#4FB6D8","#F0FCFF","#3FA9D6","waves"),
 "sakura":    ("#FFF0F4","#FFD5E1","#F3A3BC","#FFFFFF","#FFB7CB","petals"),
 "christmas": ("#FF8A8A","#E8434B","#B3232E","#FFFFFF","#7A3B2A","snow"),
 "halloween": ("#FFC46E","#FF9A35","#D9691C","#FFE6C2","#6B3FA0","pumpkin"),
 "rainbow":   ("#FFFFFF","#FFFFFF","#E8E0FF","#FFFFFF","#FFB3DD","rainbow"),
 "galaxy":    ("#7A5CD0","#4B33A0","#2A1A66","#B7A6FF","#1C1240","galaxy"),
 "diamond":   ("#EFFFFF","#BDF1FF","#7FCDEB","#FFFFFF","#9EE6FF","facets"),
 "golden":    ("#FFF1A8","#FFD24A","#D99A12","#FFF8D2","#FFC21F","crown"),
 "sunflower": ("#FFF4B8","#FFE15C","#F0B32A","#FFFBE2","#8A5634","sunflower"),
 "cottoncandy":("#FFE3F4","#E3D7FF","#B8C8FF","#FFFFFF","#FFC1E3","sprinkles"),
 "mintchoco": ("#DFFFF1","#A8F0D2","#5ECFA6","#F2FFF9","#6B3E22","chips"),
 "peach":     ("#FFE7D6","#FFC4A1","#F2956B","#FFF5EE","#FFAA80","peachleaf"),
}

def pattern(p, c):
    light, mid, dark, rim, drink, _ = c
    r = random.Random(hash(p) & 0xffff)
    g = []
    if p == "steam":
        g.append('<path d="M60,200 Q130,214 200,200" stroke="#E8CFA2" stroke-width="7" fill="none" stroke-linecap="round" opacity=".8"/>')
    elif p == "seeds":
        for (x,y) in [(70,110),(110,98),(160,104),(190,128),(62,160),(96,196),(178,184),(140,206),(196,160)]:
            g.append(f'<ellipse cx="{x}" cy="{y}" rx="3.6" ry="5.6" fill="#FFE37A" transform="rotate({r.randint(-30,30)} {x} {y})"/>')
    elif p == "drip":
        g.append('<path d="M42,64 L218,64 L216,92 Q206,112 198,96 Q190,80 178,104 Q168,126 158,98 Q150,84 138,110 Q128,128 116,96 Q106,82 94,108 Q84,124 74,96 Q64,84 54,100 Q46,108 44,92 Z" fill="#FFF3E2"/>')
    elif p == "leaf":
        for (x,y,a) in [(70,120,-30),(186,170,25),(150,206,-10)]:
            g.append(f'<g transform="rotate({a} {x} {y})"><ellipse cx="{x}" cy="{y}" rx="16" ry="8" fill="#5E9E3A" opacity=".55"/><path d="M{x-14},{y} L{x+14},{y}" stroke="#E6F6D2" stroke-width="2" opacity=".7"/></g>')
    elif p == "berries":
        for (x,y) in [(66,112),(84,104),(190,118),(176,196),(70,196),(196,170)]:
            g.append(f'<circle cx="{x}" cy="{y}" r="9" fill="#4D55B8"/><circle cx="{x-3}" cy="{y-3}" r="2.5" fill="#fff" opacity=".7"/>')
    elif p == "lemon":
        for (x,y) in [(70,190),(190,112)]:
            g.append(f'<circle cx="{x}" cy="{y}" r="16" fill="#FFF7CC" stroke="#F2C230" stroke-width="3"/>' + "".join(f'<path d="M{x},{y} L{x+13*math.cos(k*math.pi/3):.1f},{y+13*math.sin(k*math.pi/3):.1f}" stroke="#F2C230" stroke-width="2"/>' for k in range(6)))
    elif p == "melon":
        g.append('<path d="M40,186 L220,186 L220,240 L40,240 Z" fill="#6FCB5A"/><path d="M40,186 L220,186" stroke="#E9FFE0" stroke-width="7"/><path d="M40,200 L220,200" stroke="#3E9E35" stroke-width="4" opacity=".6"/>')
        for (x,y) in [(80,120),(130,104),(178,124),(104,156),(160,160)]:
            g.append(f'<ellipse cx="{x}" cy="{y}" rx="3.5" ry="6" fill="#3A2226"/>')
    elif p == "stripes":
        for k in range(-6, 10):
            x = k*30
            g.append(f'<path d="M{x},260 L{x+120},0 L{x+136},0 L{x+16},260 Z" fill="#FF8CC6" opacity=".55"/>')
    elif p == "waves":
        for y in (150, 182, 212):
            g.append(f'<path d="M30,{y} q15,-12 30,0 t30,0 t30,0 t30,0 t30,0 t30,0 t30,0" stroke="#FFFFFF" stroke-width="6" fill="none" opacity=".75" stroke-linecap="round"/>')
    elif p == "petals":
        for (x,y,a) in [(66,110,10),(186,104,-40),(176,190,60),(80,196,-20),(130,214,30)]:
            g.append(f'<g transform="rotate({a} {x} {y})"><ellipse cx="{x}" cy="{y}" rx="7" ry="11" fill="#FF9DB8"/><ellipse cx="{x}" cy="{y-3}" rx="3" ry="5" fill="#FFC6D6"/></g>')
    elif p == "snow":
        g.append('<path d="M42,64 L218,64 L217,84 Q204,102 192,86 Q180,74 168,94 Q154,112 140,88 Q128,74 114,96 Q100,112 88,88 Q76,72 62,94 Q50,104 44,86 Z" fill="#FFFFFF"/>')
        for (x,y) in [(70,150),(190,140),(120,206),(168,196)]:
            g.append(f'<g stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity=".85">' + "".join(f'<path d="M{x},{y} L{x+9*math.cos(k*math.pi/3):.1f},{y+9*math.sin(k*math.pi/3):.1f}"/>' for k in range(6)) + '</g>')
    elif p == "pumpkin":
        for x in (86, 130, 174):
            g.append(f'<path d="M{x},70 Q{x-16 if x<130 else x+16 if x>130 else x},150 {x},224" stroke="#E07A20" stroke-width="5" fill="none" opacity=".8"/>')
    elif p == "rainbow":
        cols = ["#FF6B6B","#FFA94D","#FFD93D","#6BCB77","#4D96FF","#9B72FF"]
        for i, col in enumerate(cols):
            y = 84 + i*24
            g.append(f'<rect x="20" y="{y}" width="220" height="24" fill="{col}"/>')
    elif p == "galaxy":
        g.append('<ellipse cx="100" cy="150" rx="70" ry="30" fill="#C86BFF" opacity=".35" transform="rotate(-20 100 150)"/><ellipse cx="170" cy="190" rx="50" ry="20" fill="#5CE1FF" opacity=".28"/>')
        for _ in range(26):
            x, y = r.randint(50, 210), r.randint(80, 220); rr = r.choice([1.4, 1.8, 2.4])
            g.append(f'<circle cx="{x}" cy="{y}" r="{rr}" fill="#fff" opacity="{r.uniform(.6,1):.2f}"/>')
        g.append(star(178, 110, 9, "#FFF6A8"))
        g.append(star(70, 188, 7, "#FFFFFF"))
    elif p == "facets":
        for (pts, op) in [("42,64 100,150 60,220", .35), ("100,150 160,64 218,64", .25), ("100,150 160,224 218,150", .4), ("100,150 60,224 160,224", .2)]:
            g.append(f'<polygon points="{pts}" fill="#FFFFFF" opacity="{op}"/>')
        g.append(star(186, 108, 10, "#FFFFFF")); g.append(star(76, 196, 6, "#FFFFFF"))
    elif p == "crown":
        g.append('<path d="M40,176 L220,176 L220,198 L40,198 Z" fill="#C9820C"/>')
        for x, col in ((86,"#FF4D7A"),(130,"#4DD6FF"),(174,"#7CFF6B")):
            g.append(f'<polygon points="{x},178 {x+9},187 {x},196 {x-9},187" fill="{col}" stroke="#7A4A00" stroke-width="2"/>')
        g.append(star(184, 110, 9, "#FFFFFF"))
    elif p == "sunflower":
        x, y = 176, 176
        for k in range(10):
            a = k*36
            g.append(f'<ellipse cx="{x}" cy="{y-17}" rx="7" ry="12" fill="#FFB800" transform="rotate({a} {x} {y})"/>')
        g.append(f'<circle cx="{x}" cy="{y}" r="11" fill="#8A5634"/>')
    elif p == "sprinkles":
        cols = ["#FF6B9E","#6BC6FF","#FFD84D","#8BE07A","#B58BFF"]
        for _ in range(22):
            x, y = r.randint(52, 208), r.randint(84, 216)
            g.append(f'<rect x="{x}" y="{y}" width="11" height="4" rx="2" fill="{r.choice(cols)}" transform="rotate({r.randint(0,180)} {x} {y})"/>')
    elif p == "chips":
        for _ in range(12):
            x, y = r.randint(56, 204), r.randint(90, 214)
            g.append(f'<path d="M{x-6},{y+4} L{x},{y-6} L{x+6},{y+4} Z" fill="#5A3420"/>')
    elif p == "peachleaf":
        g.append('<path d="M130,82 Q150,120 130,224" stroke="#F2956B" stroke-width="4" fill="none" opacity=".5"/>')
        g.append('<ellipse cx="186" cy="108" rx="18" ry="9" fill="#7CC26A" transform="rotate(-30 186 108)"/>')
    return "".join(g)

def star(x, y, s, col):
    pts = []
    for k in range(10):
        rr = s if k % 2 == 0 else s*0.42
        a = -math.pi/2 + k*math.pi/5
        pts.append(f"{x+rr*math.cos(a):.1f},{y+rr*math.sin(a):.1f}")
    return f'<polygon points="{" ".join(pts)}" fill="{col}"/>'

def cup_group(cid, with_shadow_base=True):
    c = CUPS[cid]; light, mid, dark, rim, drink, pat = c
    gid = f"g_{cid}"
    defs = f'''
<linearGradient id="{gid}b" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{light}"/><stop offset=".55" stop-color="{mid}"/><stop offset="1" stop-color="{dark}"/></linearGradient>
<linearGradient id="{gid}v" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff" stop-opacity="0"/><stop offset="1" stop-color="{dark}" stop-opacity=".35"/></linearGradient>
<radialGradient id="{gid}d" cx=".45" cy=".35" r=".7"><stop offset="0" stop-color="{drink}"/><stop offset="1" stop-color="{drink}" stop-opacity=".75"/></radialGradient>
<clipPath id="{gid}c"><path d="{BODY}"/></clipPath>'''
    handle_col = mid if cid != "rainbow" else "#B58BFF"
    body = f'''
<path d="M206,98 C258,92 262,182 200,178" stroke="{OL}" stroke-width="28" fill="none" stroke-linecap="round"/>
<path d="M206,98 C258,92 262,182 200,178" stroke="{handle_col}" stroke-width="16" fill="none" stroke-linecap="round"/>
<path d="M212,104 C246,102 250,150 236,160" stroke="#ffffff" stroke-width="4" fill="none" stroke-linecap="round" opacity=".6"/>
<path d="{BODY}" fill="url(#{gid}b)"/>
<g clip-path="url(#{gid}c)">{pattern(pat, c)}<path d="{BODY}" fill="url(#{gid}v)"/>
<path d="M58,92 C60,140 66,182 80,206" stroke="#ffffff" stroke-width="12" fill="none" stroke-linecap="round" opacity=".55"/>
<path d="M200,96 C198,150 192,186 180,206" stroke="{dark}" stroke-width="10" fill="none" stroke-linecap="round" opacity=".35"/></g>
<path d="{BODY}" fill="none" stroke="{OL}" stroke-width="6" stroke-linejoin="round"/>
<ellipse cx="130" cy="64" rx="90" ry="21" fill="{rim}" stroke="{OL}" stroke-width="6"/>
<ellipse cx="130" cy="65" rx="75" ry="13" fill="url(#{gid}d)"/>
<path d="M66,62 Q130,48 194,62" stroke="#000" stroke-width="5" fill="none" opacity=".12"/>
<ellipse cx="102" cy="61" rx="18" ry="4" fill="#ffffff" opacity=".45"/>'''
    return defs, body

FACES = {}
def face_svg(kind):
    E = OL
    cheeks = '<ellipse cx="84" cy="160" rx="13" ry="7.5" fill="#FF7FA0" opacity=".55"/><ellipse cx="176" cy="160" rx="13" ry="7.5" fill="#FF7FA0" opacity=".55"/>'
    def oval(x): return f'<ellipse cx="{x}" cy="140" rx="8" ry="10.5" fill="{E}"/><circle cx="{x+2.5}" cy="135.5" r="3.2" fill="#fff"/><circle cx="{x-2.5}" cy="144" r="1.4" fill="#fff"/>'
    smile = f'<path d="M116,160 Q130,172 144,160" stroke="{E}" stroke-width="5.5" fill="none" stroke-linecap="round"/>'
    if kind == "smile": return cheeks + oval(104) + oval(156) + smile
    if kind == "wink":
        return cheeks + f'<path d="M95,142 Q104,132 113,142" stroke="{E}" stroke-width="5.5" fill="none" stroke-linecap="round"/>' + oval(156) + f'<path d="M116,158 Q130,176 144,158 Z" fill="{E}"/><path d="M123,166 Q130,174 137,166 Q130,161 123,166 Z" fill="#FF6F8E"/>'
    if kind == "cat":
        return cheeks + oval(104) + oval(156) + f'<path d="M116,158 q7,9 14,0 q7,9 14,0" stroke="{E}" stroke-width="5" fill="none" stroke-linecap="round"/>' + f'<g stroke="{E}" stroke-width="3" stroke-linecap="round" opacity=".7"><path d="M62,150 L80,153"/><path d="M62,162 L80,160"/><path d="M198,150 L180,153"/><path d="M198,162 L180,160"/></g>'
    if kind == "starry":
        return cheeks + star(104, 140, 13, "#FFD23F").replace("/>", f' stroke="{E}" stroke-width="3" stroke-linejoin="round"/>') + star(156, 140, 13, "#FFD23F").replace("/>", f' stroke="{E}" stroke-width="3" stroke-linejoin="round"/>') + f'<path d="M116,158 Q130,178 144,158 Z" fill="{E}"/>'
    if kind == "love":
        def heart(x, y, s): return f'<path d="M{x},{y+s*0.9} C{x-s*1.4},{y} {x-s*0.7},{y-s*1.0} {x},{y-s*0.35} C{x+s*0.7},{y-s*1.0} {x+s*1.4},{y} {x},{y+s*0.9} Z" fill="#FF4D6D" stroke="{E}" stroke-width="3"/>'
        return cheeks + heart(104, 141, 12) + heart(156, 141, 12) + smile
    if kind == "cool":
        return cheeks + f'<rect x="82" y="128" width="40" height="24" rx="10" fill="{E}"/><rect x="138" y="128" width="40" height="24" rx="10" fill="{E}"/><path d="M122,136 L138,136" stroke="{E}" stroke-width="5"/><path d="M90,134 L102,134" stroke="#fff" stroke-width="3" opacity=".7" stroke-linecap="round"/><path d="M146,134 L158,134" stroke="#fff" stroke-width="3" opacity=".7" stroke-linecap="round"/>' + f'<path d="M118,164 Q134,170 146,158" stroke="{E}" stroke-width="5.5" fill="none" stroke-linecap="round"/>'
    if kind == "happy":
        return cheeks + f'<path d="M94,144 Q104,130 114,144" stroke="{E}" stroke-width="6" fill="none" stroke-linecap="round"/><path d="M146,144 Q156,130 166,144" stroke="{E}" stroke-width="6" fill="none" stroke-linecap="round"/>' + f'<path d="M112,156 Q130,186 148,156 Z" fill="{E}"/><path d="M120,168 Q130,180 140,168 Q130,162 120,168 Z" fill="#FF6F8E"/>'
    if kind == "ouch":
        return cheeks + f'<path d="M96,132 L112,141 L96,150" stroke="{E}" stroke-width="5.5" fill="none" stroke-linecap="round" stroke-linejoin="round"/><path d="M164,132 L148,141 L164,150" stroke="{E}" stroke-width="5.5" fill="none" stroke-linecap="round" stroke-linejoin="round"/>' + f'<path d="M114,166 q4,-6 8,0 t8,0 t8,0 t8,0" stroke="{E}" stroke-width="4.5" fill="none" stroke-linecap="round"/>' + '<path d="M186,104 Q196,120 186,126 Q176,120 186,104 Z" fill="#7FD3FF" stroke="#3A8FC2" stroke-width="2"/>'
    raise KeyError(kind)

SKIN, SKIN_D = "#FFD2B0", "#F0AE86"
def hand_back():
    return f'<path d="M6,268 C2,232 10,198 28,176 C38,164 54,166 56,182 L64,228 C60,248 40,264 6,268 Z" fill="{SKIN_D}" stroke="{OL}" stroke-width="6" stroke-linejoin="round"/>'
def hand_front():
    g = []
    fingers = [(30,176,96,18,-6),(28,196,92,18,-4),(30,215,86,17,-2),(36,233,72,15,2)]
    for (x, y, x2, h, a) in reversed(fingers):
        w = x2 - x
        g.append(f'<g transform="rotate({a} {x} {y})"><rect x="{x}" y="{y-h/2}" width="{w}" height="{h}" rx="{h/2}" fill="{SKIN}" stroke="{OL}" stroke-width="5.5"/><ellipse cx="{x2-10}" cy="{y-3}" rx="5" ry="2.6" fill="#fff" opacity=".55"/></g>')
    return "".join(g)

# ---------------------------------------------------------------- items (100x100)
def ball(c0, c1, c2, extra=""):
    return f'''<defs><radialGradient id="b" cx=".36" cy=".32" r=".75"><stop offset="0" stop-color="{c0}"/><stop offset=".55" stop-color="{c1}"/><stop offset="1" stop-color="{c2}"/></radialGradient></defs>
<circle cx="50" cy="50" r="36" fill="url(#b)" stroke="{OL}" stroke-width="4.5"/>{extra}
<ellipse cx="38" cy="34" rx="12" ry="7" fill="#fff" opacity=".75" transform="rotate(-30 38 34)"/><circle cx="62" cy="68" r="3" fill="#fff" opacity=".35"/>'''

ITEMS = {}
ITEMS["item_gold"] = ball("#FFF6B8", "#FFC928", "#D98A00", star(70, 30, 7, "#FFFFFF"))
rb = "".join(f'<path d="M0,{20+i*12} L100,{8+i*12} L100,{20+i*12} L0,{32+i*12} Z" fill="{c}"/>' for i, c in enumerate(["#FF6B6B","#FFA94D","#FFE14D","#6BCB77","#4D96FF","#9B72FF","#FF6BD5"]))
ITEMS["item_rainbow"] = f'''<defs><clipPath id="k"><circle cx="50" cy="50" r="36"/></clipPath><radialGradient id="s" cx=".35" cy=".3" r=".8"><stop offset="0" stop-color="#fff" stop-opacity=".55"/><stop offset=".6" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".22"/></radialGradient></defs>
<g clip-path="url(#k)">{rb}</g><circle cx="50" cy="50" r="36" fill="url(#s)"/><circle cx="50" cy="50" r="36" fill="none" stroke="{OL}" stroke-width="4.5"/>
<ellipse cx="38" cy="34" rx="12" ry="7" fill="#fff" opacity=".8" transform="rotate(-30 38 34)"/>'''
ITEMS["item_diamond"] = f'''<polygon points="30,24 70,24 88,44 50,88 12,44" fill="#7FE3FF" stroke="{OL}" stroke-width="4.5" stroke-linejoin="round"/>
<polygon points="30,24 42,44 12,44" fill="#C9F6FF"/><polygon points="70,24 58,44 88,44" fill="#3FB8E8"/><polygon points="42,44 58,44 50,88" fill="#A6EEFF"/><polygon points="12,44 42,44 50,88" fill="#5CD0F2"/><polygon points="58,44 88,44 50,88" fill="#2FA0D8"/><polygon points="30,24 70,24 58,44 42,44" fill="#E6FBFF"/>
<polygon points="30,24 70,24 88,44 50,88 12,44" fill="none" stroke="{OL}" stroke-width="4.5" stroke-linejoin="round"/>{star(74, 22, 8, "#FFFFFF")}'''
ITEMS["item_glow"] = f'''<defs><radialGradient id="h" cx=".5" cy=".5" r=".5"><stop offset=".55" stop-color="#FF9BF5" stop-opacity=".9"/><stop offset="1" stop-color="#FF9BF5" stop-opacity="0"/></radialGradient></defs>
<circle cx="50" cy="50" r="48" fill="url(#h)"/>''' + ball("#FFFFFF", "#D58BFF", "#7B3FE4", star(50, 52, 17, "#FFF27A").replace("/>", ' stroke="#B86A00" stroke-width="2.5" stroke-linejoin="round"/>'))
ITEMS["item_heart"] = f'''<defs><radialGradient id="r" cx=".35" cy=".3" r=".8"><stop offset="0" stop-color="#FFB3C4"/><stop offset=".5" stop-color="#FF4D6D"/><stop offset="1" stop-color="#C9184A"/></radialGradient></defs>
<path d="M50,86 C10,60 8,30 28,22 C40,17 48,24 50,32 C52,24 60,17 72,22 C92,30 90,60 50,86 Z" fill="url(#r)" stroke="{OL}" stroke-width="4.5" stroke-linejoin="round"/>
<ellipse cx="34" cy="34" rx="9" ry="5.5" fill="#fff" opacity=".8" transform="rotate(-35 34 34)"/>'''
def fly(up):
    wy = 20 if up else 34
    return f'''<ellipse cx="34" cy="{wy}" rx="17" ry="11" fill="#E6F7FF" stroke="{OL}" stroke-width="3.5" opacity=".9" transform="rotate({-30 if up else -10} 34 {wy})"/>
<ellipse cx="66" cy="{wy}" rx="17" ry="11" fill="#E6F7FF" stroke="{OL}" stroke-width="3.5" opacity=".9" transform="rotate({30 if up else 10} 66 {wy})"/>
<ellipse cx="50" cy="56" rx="24" ry="22" fill="#4B4F6B" stroke="{OL}" stroke-width="4.5"/>
<path d="M30,62 Q50,70 70,62" stroke="#7B809F" stroke-width="4" fill="none"/>
<circle cx="40" cy="48" r="10" fill="#fff" stroke="{OL}" stroke-width="3"/><circle cx="60" cy="48" r="10" fill="#fff" stroke="{OL}" stroke-width="3"/>
<circle cx="42" cy="50" r="4.5" fill="#B3122E"/><circle cx="62" cy="50" r="4.5" fill="#B3122E"/>
<path d="M40,36 L46,42 M60,36 L54,42" stroke="{OL}" stroke-width="3.5" stroke-linecap="round"/>
<path d="M44,70 Q50,66 56,70" stroke="#fff" stroke-width="3" fill="none" stroke-linecap="round"/>'''
ITEMS["item_fly1"] = fly(True); ITEMS["item_fly2"] = fly(False)
ITEMS["item_rotten"] = ball("#D8E3A0", "#9AA84E", "#5E6B26", '<circle cx="64" cy="40" r="6" fill="#6B5A2A" opacity=".6"/><circle cx="34" cy="62" r="8" fill="#6B5A2A" opacity=".5"/><circle cx="60" cy="70" r="4" fill="#6B5A2A" opacity=".6"/>' + f'<path d="M38,52 L46,56 M62,52 L54,56" stroke="{OL}" stroke-width="4" stroke-linecap="round"/><path d="M42,68 Q50,62 58,68" stroke="{OL}" stroke-width="4" fill="none" stroke-linecap="round"/>') + '<path d="M28,10 q-6,6 0,12 t0,12" stroke="#8DB43A" stroke-width="3.5" fill="none" stroke-linecap="round" opacity=".8"/><path d="M72,8 q6,6 0,12 t0,12" stroke="#8DB43A" stroke-width="3.5" fill="none" stroke-linecap="round" opacity=".8"/>'
ITEMS["item_bomb"] = f'''<defs><radialGradient id="bb" cx=".35" cy=".3" r=".8"><stop offset="0" stop-color="#7A7F99"/><stop offset=".5" stop-color="#3A3D52"/><stop offset="1" stop-color="#16172A"/></radialGradient></defs>
<path d="M60,22 Q70,6 84,12" stroke="#B07A3A" stroke-width="5" fill="none" stroke-linecap="round"/>
<circle cx="48" cy="56" r="32" fill="url(#bb)" stroke="{OL}" stroke-width="4.5"/>
<rect x="50" y="16" width="18" height="14" rx="4" fill="#5C5F78" stroke="{OL}" stroke-width="4" transform="rotate(25 59 23)"/>
<ellipse cx="36" cy="42" rx="10" ry="6" fill="#fff" opacity=".55" transform="rotate(-30 36 42)"/>
<path d="M38,60 L44,64 M58,60 L52,64" stroke="#FF5A5A" stroke-width="4" stroke-linecap="round"/><path d="M42,72 Q48,68 54,72" stroke="#FF5A5A" stroke-width="3.5" fill="none" stroke-linecap="round"/>'''
# UI currency icons
ITEMS["icon_coin"] = f'''<defs><radialGradient id="c" cx=".35" cy=".3" r=".8"><stop offset="0" stop-color="#FFF3A6"/><stop offset=".6" stop-color="#FFC21F"/><stop offset="1" stop-color="#D98800"/></radialGradient></defs>
<circle cx="50" cy="50" r="38" fill="url(#c)" stroke="{OL}" stroke-width="5"/><circle cx="50" cy="50" r="27" fill="none" stroke="#E8A000" stroke-width="4"/>
<path d="M36,40 L64,40 L60,64 Q50,70 40,64 Z" fill="#FFF8D6" stroke="#B87400" stroke-width="3.5" stroke-linejoin="round"/><path d="M63,45 Q72,46 70,54 Q68,60 61,58" stroke="#B87400" stroke-width="3.5" fill="none"/>
<ellipse cx="38" cy="30" rx="10" ry="5" fill="#fff" opacity=".7" transform="rotate(-30 38 30)"/>'''
ITEMS["icon_gem"] = f'''<polygon points="28,22 72,22 90,42 50,90 10,42" fill="#FF6FB5" stroke="{OL}" stroke-width="5" stroke-linejoin="round"/>
<polygon points="28,22 40,42 10,42" fill="#FFB3DA"/><polygon points="72,22 60,42 90,42" fill="#E0408E"/><polygon points="40,42 60,42 50,90" fill="#FF8CC6"/><polygon points="10,42 40,42 50,90" fill="#FF5AA8"/><polygon points="60,42 90,42 50,90" fill="#C92E7C"/><polygon points="28,22 72,22 60,42 40,42" fill="#FFD6EC"/>
<polygon points="28,22 72,22 90,42 50,90 10,42" fill="none" stroke="{OL}" stroke-width="5" stroke-linejoin="round"/>{star(76, 20, 8, "#FFFFFF")}'''

# particles (white, tinted in SpriteKit)
PARTS = {
 "fx_dot": '<defs><radialGradient id="d"><stop offset="0" stop-color="#fff"/><stop offset=".45" stop-color="#fff" stop-opacity=".8"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs><circle cx="32" cy="32" r="32" fill="url(#d)"/>',
 "fx_star": star(32, 32, 30, "#FFFFFF"),
 "fx_heart": '<path d="M32,58 C4,40 4,16 18,10 C26,7 30,12 32,18 C34,12 38,7 46,10 C60,16 60,40 32,58 Z" fill="#fff"/>',
 "fx_confetti": '<rect x="14" y="24" width="36" height="16" rx="4" fill="#fff"/>',
 "fx_ring": '<circle cx="32" cy="32" r="26" fill="none" stroke="#fff" stroke-width="6"/>',
}

def main():
    # cups
    for cid in CUPS:
        defs, body = cup_group(cid)
        imageset(f"cup_{cid}", svgdoc(260, 260, body, defs), 260, 260)
    for k in ["smile","wink","cat","starry","love","cool","happy","ouch"]:
        imageset(f"face_{k}", svgdoc(260, 260, face_svg(k)), 260, 260, shadow=False)
    imageset("hand_back", svgdoc(260, 280, hand_back()), 260, 280, shadow=False)
    imageset("hand_front", svgdoc(260, 280, hand_front()), 260, 280)
    for n, b in ITEMS.items():
        imageset(n, svgdoc(100, 100, b), 100, 100, shadow=not n.startswith("icon_"))
    for n, b in PARTS.items():
        imageset(n, svgdoc(64, 64, b), 64, 64, shadow=False, scales=(2,))
    # preview sheet
    sheet = Image.new("RGBA", (1600, 900), (140, 200, 240, 255))
    x, y = 0, 0
    for cid in CUPS:
        im = Image.open(f"{XC}/cup_{cid}.imageset/cup_{cid}@2x.png").resize((200, 200))
        fc = Image.open(f"{XC}/face_smile.imageset/face_smile@2x.png").resize((200, 200))
        sheet.alpha_composite(im, (x, y)); sheet.alpha_composite(fc, (x, y))
        x += 160
        if x > 1450: x = 0; y += 210
    x = 0; y = 660
    for n in list(ITEMS) + ["face_happy", "face_ouch", "face_cool", "face_starry"]:
        p = f"{XC}/{n}.imageset/{n}@2x.png"
        im = Image.open(p).resize((110, 110)) if not n.startswith("face") else Image.open(p).resize((150,150))
        sheet.alpha_composite(im, (x, y)); x += 115
    sheet.save(f"{PREV}/sheet.png")
    print("done")

if __name__ == "__main__":
    main()
