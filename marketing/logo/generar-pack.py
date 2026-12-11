# Genera pack.html con todas las versiones del logo. Uso: python3 generar-pack.py "Kaushan Script"
import sys
FUENTE = sys.argv[1] if len(sys.argv) > 1 else "Kaushan Script"
PIEZAS = {
 "logotipo": '<div class="lt"><span class="sol">solución</span><span class="ya">YA</span></div>',
 "logotipo-eslogan": '<div class="col"><div class="lt"><span class="sol">solución</span><span class="ya">YA</span></div><p class="esl">Viví de tu oficio</p></div>',
 "isotipo": '<div class="iso"><span class="sol">solución</span><span class="ya">YA</span></div>',
 "isotipo-mini": '<div class="iso mini"><span class="ya">YA</span></div>',
 "isologo-horizontal": '<div class="row"><div class="iso"><span class="sol">solución</span><span class="ya">YA</span></div><div class="lt"><span class="sol">solución</span><span class="ya">YA</span></div></div>',
 "isologo-horizontal-eslogan": '<div class="row"><div class="iso"><span class="sol">solución</span><span class="ya">YA</span></div><div class="col izq"><div class="lt"><span class="sol">solución</span><span class="ya">YA</span></div><p class="esl">Viví de tu oficio</p></div></div>',
 "isologo-vertical-eslogan": '<div class="col"><div class="iso"><span class="sol">solución</span><span class="ya">YA</span></div><div class="lt"><span class="sol">solución</span><span class="ya">YA</span></div><p class="esl">Viví de tu oficio</p></div>',
}
# versión: (fondo de muestra, clase)
VERSIONES = {"color": "#F6F2EC", "negativo": "#14202E", "sobre-naranja": "#FF5A1F", "mono-negro": "#FFFFFF", "mono-blanco": "#14202E"}
celdas = ""
for v, bg in VERSIONES.items():
    for n, h in PIEZAS.items():
        celdas += f'<figure style="background:{bg}"><div class="pieza v-{v}" data-export="{n}--{v}">{h}</div><figcaption>{n} · {v}</figcaption></figure>\n'
f = FUENTE.replace(" ", "+")
open("pack.html", "w").write(f'''<!DOCTYPE html><html lang="es-AR"><head><meta charset="utf-8"><title>solución YA · pack de logo</title>
<link href="https://fonts.googleapis.com/css2?family={f}&family=Outfit:wght@600;800;900&display=swap" rel="stylesheet">
<style>
*{{margin:0;padding:0;box-sizing:border-box}}
body{{width:2000px;font-family:Outfit,sans-serif;background:#E3DCD2;padding:50px;display:grid;grid-template-columns:repeat(4,1fr);gap:18px}}
figure{{border-radius:18px;min-height:300px;display:flex;flex-direction:column;align-items:center;justify-content:center;padding:30px 16px 46px;position:relative}}
figcaption{{position:absolute;bottom:12px;font-size:14px;font-weight:600;color:#8A96A3}}
.pieza{{display:inline-flex;padding:18px;--t:#14202E;--y:#FF5A1F;--cb:#FF5A1F;--ct:#FFFFFF;--cy:#14202E;color:var(--t)}}
.v-negativo{{--t:#FFFFFF}}
.v-sobre-naranja{{--t:#FFFFFF;--y:#14202E;--cb:#FFFFFF;--ct:#14202E;--cy:#FF5A1F}}
.v-mono-negro{{--t:#14202E;--y:#14202E;--cb:#14202E;--ct:#FFFFFF;--cy:#FFFFFF}}
.v-mono-blanco{{--t:#FFFFFF;--y:#FFFFFF;--cb:#FFFFFF;--ct:#14202E;--cy:#14202E}}
.sol{{font-family:"{FUENTE}",cursive;font-weight:400}}
.ya{{font-weight:900;letter-spacing:.02em;color:var(--y)}}
.lt{{font-size:72px;line-height:1.2;display:flex;align-items:baseline;gap:.14em;white-space:nowrap}}
.lt .ya{{font-size:.92em}}
.esl{{font-weight:600;font-size:24px;opacity:.85;letter-spacing:.01em;white-space:nowrap}}
.col{{display:flex;flex-direction:column;align-items:center;gap:8px}}
.col.izq{{align-items:flex-start;gap:2px}}
.row{{display:flex;align-items:center;gap:22px}}
.row .lt{{font-size:64px}}
.iso{{width:150px;height:150px;border-radius:38px;background:var(--cb);display:flex;flex-direction:column;align-items:center;justify-content:center;line-height:1}}
.iso .sol{{color:var(--ct);font-size:34px;margin-bottom:-2px}}
.iso .ya{{color:var(--cy);font-size:62px}}
.iso.mini{{border-radius:50%}} .iso.mini .ya{{font-size:66px}}
.col .iso{{margin-bottom:10px}}
</style></head><body>
{celdas}</body></html>''')
print("pack.html con", len(PIEZAS) * len(VERSIONES), "piezas en", FUENTE)
