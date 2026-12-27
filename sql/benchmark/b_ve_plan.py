# Vẽ các file .sqlplan của một module thành PNG bằng Microsoft Edge: python sql/benchmark/b_ve_plan.py [b|d]
# File .sqlplan gốc mở được bằng SSMS để xem đầy đủ; ảnh chỉ tóm tắt toán tử, bảng/chỉ mục, số dòng thật và logical reads.
import html, pathlib, subprocess, sys, tempfile, xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
N = '{http://schemas.microsoft.com/sqlserver/2004/07/showplan}'
IMG = pathlib.Path('docs/gd2', sys.argv[1] if len(sys.argv) > 1 else 'b', 'img').resolve()
EDGE = r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'

def con(node):                       # các RelOp con gần nhất
    for c in node:
        if c.tag == N + 'RelOp': yield c
        else: yield from con(c)

def cua_minh(op, tag):               # phần tử thuộc toán tử này, không đi vào toán tử con
    for c in op:
        if c.tag == N + 'RelOp': continue
        if c.tag == N + tag: yield c
        yield from cua_minh(c, tag)

def ve(op, tong):
    chi = list(con(op)); cost = float(op.get('EstimatedTotalSubtreeCost'))
    pct = max(0, cost - sum(float(c.get('EstimatedTotalSubtreeCost')) for c in chi)) / tong * 100 if tong else 0
    ten = op.get('PhysicalOp')
    obj = next(cua_minh(op, 'Object'), None)
    o = '' if obj is None else '.'.join(x.strip('[]') for x in (obj.get('Table'), obj.get('Index')) if x)
    rt = list(cua_minh(op, 'RunTimeCountersPerThread'))
    dong = sum(int(r.get('ActualRows', 0)) for r in rt); reads = sum(int(r.get('ActualLogicalReads', 0)) for r in rt)
    mau = '#fde2e0' if 'Scan' in ten and obj is not None else '#dff3e3' if 'Seek' in ten else '#f3f4f6'
    s = f'<li><div class=op style="background:{mau}"><b>{html.escape(ten)}</b> <span>{pct:.0f}%</span>'
    if o: s += f'<br><code>{html.escape(o)}</code>'
    s += f'<br>{dong:,} dòng thật' + (f' · {reads:,} logical reads' if reads else '') + '</div>'
    return s + ('<ul>' + ''.join(ve(c, tong) for c in chi) + '</ul>' if chi else '') + '</li>'

def anh(f):
    root = ET.parse(f).getroot()
    op = next(con(next(root.iter(N + 'QueryPlan'))))
    than = ve(op, float(op.get('EstimatedTotalSubtreeCost')))
    cao = 110 + 74 * than.count('class=op')
    trang = ('<meta charset=utf-8><style>body{font:15px Segoe UI;margin:16px;background:#fff}ul{list-style:none;margin:0 0 0 14px;padding:0 0 0 22px;border-left:2px solid #c9cdd3}'
             '.op{display:inline-block;padding:5px 12px;margin:4px 0;border:1px solid #c9cdd3;border-radius:4px}span{color:#666}code{font-size:13px}</style>'
             f'<h3 style="margin:0 0 6px">{f.stem} — actual execution plan</h3><ul style="border:0;margin:0;padding:0">{than}</ul>')
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as d:
        p = pathlib.Path(d, 'p.html'); p.write_text(trang, encoding='utf-8')
        subprocess.run([EDGE, '--headless', '--disable-gpu', f'--user-data-dir={d}', f'--window-size=900,{cao}',
                        f'--screenshot={f.with_suffix(".png")}', p.as_uri()], capture_output=True, timeout=60)
    assert f.with_suffix('.png').exists(), f
with ThreadPoolExecutor(4) as ex: list(ex.map(anh, sorted(IMG.glob('*[0-9]-*.sqlplan'))))
