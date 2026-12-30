"""Render measured results and actual XML plans; never synthesize benchmark values.

Usage: python sql/benchmark/render_results.py <evidence-directory>
Requires matplotlib; uses only Python's standard library for parsing/statistics.
"""
import csv
import json
import statistics
import sys
import xml.etree.ElementTree as ET
from collections import Counter, defaultdict
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

folder = Path(sys.argv[1]).resolve()
result = json.loads((folder / "results.json").read_text(encoding="utf-8-sig"))
if not result["Complete"] or any(c["Result"] != "PASS" for c in result["Checks"]):
    raise SystemExit("Incomplete/failed run: no publication of charts.")
groups = defaultdict(list)
for sample in result["Samples"]:
    groups[sample["Dataset"], sample["Query"], sample["Variant"]].append(sample)
summary = []
for (dataset, query, variant), values in groups.items():
    row = {"Dataset": dataset, "Query": query, "Variant": variant, "N": len(values)}
    for field in ("LogicalReads", "PhysicalReads", "CpuMs", "ElapsedMs", "ClientMs", "LogBytes"):
        numbers = [s[field] for s in values if s[field] is not None]
        if numbers:
            row[field + "Median"] = statistics.median(numbers)
            row[field + "Min"] = min(numbers)
            row[field + "Max"] = max(numbers)
    row["RowCounts"] = "/".join(map(str, values[0]["RowCounts"]))
    summary.append(row)
fields = list(dict.fromkeys(k for row in summary for k in row))
with (folder / "summary.csv").open("w", encoding="utf-8", newline="") as file:
    writer = csv.DictWriter(file, fields)
    writer.writeheader()
    writer.writerows(summary)
(folder / "summary.json").write_text(json.dumps(summary, indent=2), encoding="utf-8")

queries = list(dict.fromkeys(s["Query"] for s in result["Samples"]))
datasets = list(dict.fromkeys(s["Dataset"] for s in result["Samples"]))
fig, axes = plt.subplots(len(datasets), 2, figsize=(16, 5 * len(datasets)), squeeze=False)
colors = {"Without": "#64748b", "With": "#0e7490"}
for row, dataset in enumerate(datasets):
    for col, metric in enumerate(("LogicalReads", "ElapsedMs")):
        ax = axes[row, col]
        for variant, offset in (("Without", -0.18), ("With", 0.18)):
            data = [[s[metric] for s in groups[dataset, q, variant]] for q in queries]
            boxes = ax.boxplot(data, positions=[i + offset for i in range(len(queries))],
                               widths=0.3, patch_artist=True, manage_ticks=False,
                               medianprops={"color": "black"})
            for patch in boxes["boxes"]:
                patch.set_facecolor(colors[variant])
                patch.set_alpha(0.7)
            ax.plot([], [], color=colors[variant], lw=8, label=variant + " candidate")
        ax.set_xticks(range(len(queries)), [q.replace("A63_", "") for q in queries], rotation=20)
        ax.set_ylabel("Logical reads (8-KB pages; log scale)" if col == 0 else "SQL execution elapsed (ms)")
        if col == 0:
            ax.set_yscale("log")
        ax.set_title(f"{dataset} / {result['DataMode']} / {metric}")
        ax.grid(axis="y", alpha=0.25)
        ax.legend(fontsize=8)
fig.suptitle("Module A: measured warm-cache samples; ABBA, no timing with plan capture", fontsize=13)
fig.tight_layout(rect=(0, 0, 1, 0.96))
fig.savefig(folder / "io-time-comparison.png", dpi=150)
plt.close(fig)

ns = {"s": "http://schemas.microsoft.com/sqlserver/2004/07/showplan"}
plan_index = []
for run in result["Runs"]:
    for plan in run["Plans"]:
        candidates = []
        statement_summaries = []
        for name in plan["Files"]:
            root = ET.parse(folder / name).getroot()
            for statement in root.findall(".//s:StmtSimple", ns):
                nodes = statement.findall(".//s:RelOp", ns)
                if nodes:
                    candidates.append((len(nodes), name, statement))
                    statement_summaries.append({
                        "File": name, "Text": statement.get("StatementText"),
                        "Operators": dict(Counter(n.get("PhysicalOp") for n in nodes)),
                        "Parameters": [p.attrib for p in statement.findall(".//s:ParameterList/s:ColumnReference", ns)],
                        "Warnings": [ET.tostring(w, encoding="unicode") for w in statement.findall(".//s:Warnings", ns)],
                    })
        if not candidates:
            raise RuntimeError("No operator tree in saved XML plan")
        _, name, statement = max(candidates, key=lambda c: c[0])
        root_op = statement.find("./s:QueryPlan/s:RelOp", ns)
        lines, nodes_info = [], []

        def walk(node, depth=0):
            counters = node.findall("./s:RunTimeInformation/s:RunTimeCountersPerThread", ns)
            actual = sum(float(c.get("ActualRows", 0)) for c in counters) if counters else None
            executions = sum(float(c.get("ActualExecutions", 0)) for c in counters) if counters else None
            objects = node.findall("./*/s:Object", ns)
            targets = ", ".join(o.get("Index", o.get("Table", "")) for o in objects)
            scan = node.find("./s:IndexScan", ns)
            lookup = scan is not None and scan.get("Lookup") in ("1", "true")
            physical, logical = node.get("PhysicalOp"), node.get("LogicalOp")
            label = f"[{node.get('NodeId')}] {physical} / {logical}"
            if lookup:
                label += " [KEY LOOKUP]"
            runtime = f"rows={actual:g}, exec={executions:g}" if counters else "rows/exec=n/a (no runtime counter)"
            label += f" | {runtime}, est.rows={float(node.get('EstimateRows', 0)):g}"
            if targets:
                label += " | " + targets
            lines.append((depth, label, "#c2410c" if lookup else "#0e7490" if "Index" in physical else "#1e293b"))
            nodes_info.append({"NodeId": node.get("NodeId"), "PhysicalOp": physical,
                               "LogicalOp": logical, "ActualRows": actual,
                               "ActualExecutions": executions, "KeyLookup": lookup,
                               "Targets": targets, "HasRuntimeCounters": bool(counters)})
            for child in node.findall("./*/s:RelOp", ns):
                walk(child, depth + 1)

        walk(root_op)
        if not any(n["HasRuntimeCounters"] for n in nodes_info):
            raise RuntimeError("Estimated-only plan; actual execution evidence required")
        title = f"{run['Dataset']} / {result['DataMode']} / {plan['Variant']} / {plan['Query']}"
        height = max(4.5, 1.7 + len(lines) * 0.27)
        fig, ax = plt.subplots(figsize=(24, height))
        ax.set_axis_off()
        ax.set_xlim(0, 1)
        ax.set_ylim(0, len(lines) + 3)
        ax.text(0, len(lines) + 2, title, fontsize=13, weight="bold")
        ax.text(0, len(lines) + 1, f"Actual XML source: {name} | dominant operator tree; other statements remain in .sqlplan", fontsize=8)
        for i, (depth, label, color) in enumerate(lines):
            ax.text(0.006 + depth * 0.015, len(lines) - i, label, fontsize=7.5,
                    family="DejaVu Sans Mono", color=color, va="center")
        png = f"{run['Dataset']}-{plan['Variant']}-{plan['Query']}-actual.png"
        fig.tight_layout()
        fig.savefig(folder / png, dpi=135)
        plt.close(fig)
        warnings = [ET.tostring(w, encoding="unicode") for w in statement.findall(".//s:Warnings", ns)]
        plan_index.append({"Dataset": run["Dataset"], "Query": plan["Query"], "Variant": plan["Variant"],
                           "DominantPlanFile": name, "AllPlanFiles": plan["Files"], "Image": png,
                           "StatementText": statement.get("StatementText"), "Operators": nodes_info,
                           "Warnings": warnings, "Statements": statement_summaries})
for plan in plan_index:
    if plan["Query"] != "A63_MONTH_ALL":
        continue
    for statement in plan["Statements"]:
        if not any("SpillToTempDb" in w for w in statement["Warnings"]):
            continue
        xml = ET.parse(folder / statement["File"]).getroot()
        sort = next(n for n in xml.findall(".//s:RelOp", ns)
                    if n.get("PhysicalOp") == "Sort" and n.find(".//s:SpillToTempDb", ns) is not None)
        counters = sort.findall("./s:RunTimeInformation/s:RunTimeCountersPerThread", ns)
        rows = sum(float(c.get("ActualRows", 0)) for c in counters)
        spill = sort.find(".//s:SpillToTempDb", ns)
        detail = sort.find(".//s:SortSpillDetails", ns)
        fig, ax = plt.subplots(figsize=(13, 5))
        ax.set_axis_off()
        ax.text(0.02, 0.95, f"{plan['Dataset']} / {result['DataMode']} / {plan['Variant']} / detail Sort", weight="bold", fontsize=14)
        ax.text(0.02, 0.85, f"Actual XML: {statement['File']}", fontsize=9)
        ax.text(0.1, 0.58, f"Sort Node {sort.get('NodeId')}\nactual rows = {rows:g}\nORDER BY MaNV, NgayTap, MaLH",
                fontsize=12, bbox={"boxstyle": "round", "facecolor": "#ffedd5"})
        ax.text(0.1, 0.18, "Table Scan #PhanLoai\n(materialized report details)", fontsize=12,
                bbox={"boxstyle": "round", "facecolor": "#e0f2fe"})
        ax.annotate("", xy=(0.2, 0.54), xytext=(0.2, 0.35), arrowprops={"arrowstyle": "->", "lw": 2})
        ax.text(0.56, 0.58, "Actual warning: SpillToTempDb\n" +
                "\n".join(f"{k} = {v}" for k, v in {**spill.attrib, **detail.attrib}.items()), fontsize=11)
        ax.text(0.02, 0.01, "Extract rendered from actual runtime plan; not an SSMS screenshot. Other operators remain in the XML.", fontsize=8)
        png = f"{plan['Dataset']}-{plan['Variant']}-detail-sort-spill.png"
        fig.tight_layout()
        fig.savefig(folder / png, dpi=150)
        plt.close(fig)
        plan["SortSpillImage"] = png
        break
(folder / "plan-index.json").write_text(json.dumps(plan_index, indent=2, ensure_ascii=False), encoding="utf-8")
print(f"Rendered {len(summary)} groups, {len(plan_index)} actual-plan images and comparison chart.")
