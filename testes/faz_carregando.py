# Monta pagina/casca.html (a tela de carregando) com a pintura, o brasão e os números dentro dela,
# para aparecer inteira antes de o jogo baixar. Mexeu em pagina/casca_base.html? Rode de novo:
# python -I testes/faz_carregando.py
import sys, base64, io, os
sys.path.insert(0, "C:/JogoArena/ia_local/recorte/py")
from PIL import Image, ImageDraw, ImageFont, ImageFilter
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

def cola(im, tipo, **k):
    b = io.BytesIO(); im.save(b, tipo, **k)
    print(tipo, im.size, len(b.getvalue()) // 1024, "KB")
    return "data:image/%s;base64,%s" % (tipo.lower(), base64.b64encode(b.getvalue()).decode())

fundo = Image.open("arte/menu/tela_guerra.jpg").convert("RGB").resize((1120, 640), Image.LANCZOS)
br = Image.open("arte/menu/logo.png").convert("RGBA"); br.thumbnail((460, 460), Image.LANCZOS)

# Números em letra gótica, metal quente com contorno escuro
L, A, e = 58, 92, 3
f = ImageFont.truetype("fontes/GrenzeGotisch.ttf", 92 * e)
try: f.set_variation_by_axes([800])
except Exception as x: print("sem peso:", x)
tira = Image.new("RGBA", (L * 11, A))
for i, s in enumerate("0123456789%"):
    m = Image.new("L", (L * e, A * e)); d = ImageDraw.Draw(m)
    fo = f
    x0, y0, x1, y1 = d.textbbox((0, 0), s, font=fo, anchor="ls")
    if x1 - x0 > (L - 8) * e:
        fo = ImageFont.truetype("fontes/GrenzeGotisch.ttf", int(92 * e * (L - 8) * e / (x1 - x0)))
        try: fo.set_variation_by_axes([800])
        except Exception: pass
        x0, y0, x1, y1 = d.textbbox((0, 0), s, font=fo, anchor="ls")
    d.text(((L * e - (x1 - x0)) / 2 - x0, 76 * e), s, font=fo, fill=255, anchor="ls")
    cor = Image.new("RGBA", m.size)
    for y in range(m.size[1]):
        t = min(max((y / e - 18) / 58, 0), 1); a, b = ((255, 240, 190), (255, 176, 70)) if t < .55 else ((255, 176, 70), (206, 74, 22)); k = t / .55 if t < .55 else (t - .55) / .45
        cor.paste(tuple(int(a[j] + (b[j] - a[j]) * k) for j in range(3)) + (255,), (0, y, m.size[0], y + 1))
    borda = m.filter(ImageFilter.MaxFilter(13))
    q = Image.new("RGBA", m.size); q.paste((24, 10, 8, 255), (0, 0), borda); q.paste(cor, (0, 0), m)
    tira.paste(q.resize((L, A), Image.LANCZOS), (i * L, 0))

s = open("pagina/casca_base.html", encoding="utf-8").read()
for k, v in {"@FUNDO@": cola(fundo, "JPEG", quality=68, optimize=True, progressive=True), "@BRASAO@": cola(br, "WEBP", quality=84), "@NUMEROS@": cola(tira, "PNG", optimize=True), "@LARG@": str(L), "@ALTO@": str(A)}.items():
    assert k in s; s = s.replace(k, v)
open("pagina/casca.html", "w", encoding="utf-8", newline="\n").write(s)
tira.save(sys.argv[1]) if len(sys.argv) > 1 else None
print("pagina/casca.html", len(s) // 1024, "KB")
