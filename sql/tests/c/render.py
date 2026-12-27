"""Render operator trees from actual XML plans. Requires Graphviz dot."""

import subprocess
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

out = Path(__file__).resolve().parents[3] / "docs/gd2/c/img"
labels = {
    "gate": "Quyền vào",
    "open": "Phiên mở",
    "slot": "Giờ bận",
    "member": "Lịch gói",
    "due": "Đến giờ",
    "month": "Theo tháng",
}
if "--large" in sys.argv:
    out = out / "large"
    labels["present"] = "Phiên tại T"
for name, title in labels.items():
    lines = [
        "digraph plan {",
        'graph [rankdir=LR, bgcolor="white", pad=0.2, nodesep=0.35];',
        'node [shape=box, style="rounded,filled", fontname="Arial", fontsize=11];',
        'edge [color="#64748b"];',
    ]
    for phase, label, color in [
        ("before", "Trước", "#fef3c7"),
        ("after", "Sau", "#ccfbf1"),
    ]:
        tree = ET.parse(out / f"{phase}-{name}.sqlplan")
        parent = {child: node for node in tree.iter() for child in node}
        lines.append(
            f'subgraph cluster_{phase} {{ label="{title} · {label}"; color="#cbd5e1";'
        )
        for node in tree.iterfind(".//{*}RelOp"):
            ident = phase + node.get("NodeId")
            op = node.get("PhysicalOp")
            obj = node.find("./*/{*}Object")
            idx = obj.get("Index", obj.get("Table")) if obj is not None else ""
            reads = sum(
                int(t.get("ActualLogicalReads", 0))
                for t in node.findall(
                    "./{*}RunTimeInformation/{*}RunTimeCountersPerThread"
                )
            )
            lines.append(
                f'{ident} [fillcolor="{color}", label="{op}\\n{idx}\\n{reads} logical reads"];'
            )
            p = parent[node]
            while p in parent and not p.tag.endswith("}RelOp"):
                p = parent[p]
            if p.tag.endswith("}RelOp"):
                lines.append(f"{ident} -> {phase}{p.get('NodeId')};")
        lines.append("}")
    lines.append("}")
    subprocess.run(
        ["dot", "-Tpng", "-o", out / f"{name}.png"],
        input="\n".join(lines),
        text=True,
        check=True,
    )
