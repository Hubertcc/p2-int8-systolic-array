"""Render the two RTL dataflow diagrams as standalone SVGs."""
from pathlib import Path
from html import escape

OUT = Path(__file__).resolve().parents[1] / "docs"
OUT.mkdir(exist_ok=True)
INK, MUTED, BLUE, GREEN = "#202e3f", "#51647a", "#2859a4", "#087d73"
BG, PAPER, GRID = "#f3f7fc", "#fff", "#d7e2ee"

def start(title, desc, width, height):
    return [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" width="{width}" height="{height}" role="img">',
            f"<title>{escape(title)}</title><desc>{escape(desc)}</desc>",
            '<defs><marker id="arrow" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0 0L10 5L0 10z" fill="context-stroke"/></marker></defs>',
            f'<rect width="100%" height="100%" rx="20" fill="{BG}"/>']

def text(svg, x, y, value, size=16, color=INK, weight=400, anchor="start"):
    svg.append(f'<text x="{x}" y="{y}" fill="{color}" font-family="Arial,sans-serif" font-size="{size}" font-weight="{weight}" text-anchor="{anchor}">{escape(value)}</text>')

def box(svg, x, y, w, h, title, detail="", tint=PAPER):
    svg.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="9" fill="{tint}" stroke="{GRID}" stroke-width="1.5"/>')
    text(svg,x+w/2,y+(h/2-5 if detail else h/2+6),title,17,INK,700,"middle")
    if detail:
        text(svg,x+w/2,y+h/2+17,detail,13,MUTED,400,"middle")

def arrow(svg, path, color=INK):
    # A fixed fill for the arrowhead keeps the SVG portable across renderers.
    marker = {INK:"ink", BLUE:"blue", GREEN:"green"}[color]
    svg.append(f'<path d="{path}" stroke="{color}" stroke-width="2" fill="none" marker-end="url(#{marker})"/>')

def finish(svg, name):
    svg[2] = "<defs>" + "".join(
        f'<marker id="{key}" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="6" markerHeight="6" orient="auto"><path d="M0 0L10 5L0 10z" fill="{color}"/></marker>'
        for key,color in [("ink",INK),("blue",BLUE),("green",GREEN)]) + "</defs>"
    (OUT/name).write_text("\n".join(svg+["</svg>",""]),encoding="utf-8")

def pe_diagram():
    s = start("Processing element","Registered A/B forwarding and a two-stage signed MAC.",1040,440)
    text(s,36,49,"Processing element",28,INK,700)
    text(s,36,77,"Registered operand forwarding and a local signed accumulator",16,MUTED)
    text(s,36,128,"A / valid A",16,BLUE,700)
    text(s,36,201,"B / valid B",16,GREEN,700)
    arrow(s,"M133 123 H232",BLUE)
    arrow(s,"M133 196 H232",GREEN)
    box(s,232,97,182,54,"A hop register")
    box(s,232,170,182,54,"B hop register")
    arrow(s,"M414 123 H532",BLUE)
    arrow(s,"M414 196 H532",GREEN)
    text(s,545,128,"A east / valid A",15,BLUE)
    text(s,545,201,"B south / valid B",15,GREEN)
    arrow(s,"M151 123 V275 H232",BLUE)
    arrow(s,"M184 196 V312 H232",GREEN)
    box(s,232,250,182,86,"INT8 multiply","both valids required","#e6effd")
    arrow(s,"M414 293 H452")
    box(s,452,250,176,86,"Product register","INT16 + pending","#e6effd")
    arrow(s,"M628 293 H666")
    box(s,666,250,128,86,"Signed add","33-bit sum")
    arrow(s,"M794 293 H832")
    box(s,832,250,174,86,"Accumulator","INT32 + commit","#dbf4f0")
    arrow(s,"M920 336 V365 H730 V337")
    text(s,36,408,"Input at edge n. Accumulator writes at n + 1 if pending. Clear cancels in-flight work.",15,MUTED)
    finish(s,"pe.svg")

def array_diagram():
    s = start("4×4 output-stationary array","Four west A lanes and four north B lanes enter a registered PE grid with boundary skew.",1000,650)
    text(s,36,49,"4×4 output-stationary array",28,INK,700)
    text(s,36,77,"Each input beat carries one column of A and one row of B",16,MUTED)
    for col in range(4):
        x=296+col*145
        text(s,x+50,115,f"B lane {col}",15,GREEN,700,"middle")
        box(s,x,132,100,36,f"+{col} cycles",tint="#dbf4f0")
        arrow(s,f"M{x+50} 168 V215",GREEN)
    for row in range(4):
        y=215+row*77
        text(s,36,y+31,f"A lane {row}",15,BLUE,700)
        box(s,140,y+9,110,36,f"+{row} cycles",tint="#e6effd")
        arrow(s,f"M250 {y+27} H296",BLUE)
        for col in range(4):
            x=296+col*145
            box(s,x,y,100,55,f"PE {row},{col}")
            if col<3: arrow(s,f"M{x+100} {y+27} H{x+145}",BLUE)
            if row<3: arrow(s,f"M{x+50} {y+55} V{y+77}",GREEN)
    s.append(f'<rect x="296" y="539" width="535" height="47" rx="9" fill="#dbf4f0"/>')
    text(s,563,568,"D² local INT32 sums → row-major readout → one word / cycle",16,INK,700,"middle")
    text(s,36,620,"The same grid generator builds 8×8 and 16×16. Lane i / j is delayed i / j cycles.",15,MUTED)
    finish(s,"array.svg")

if __name__ == "__main__":
    pe_diagram()
    array_diagram()
