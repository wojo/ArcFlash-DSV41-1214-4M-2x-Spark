#!/usr/bin/env python3
"""Generate all 12 publication charts for ArcFlash v1.8.0 (2x retina PNGs).

Visual honesty rule:
  - SOLID bars / lines = Unpruned 6/6 routing + Pure FP8 or native compressed KV (zero compromises)
  - HATCHED (///) bars / dashed lines = Expert top-p pruning, sub-2.8bpw QAD, 4-bit/FP4 KV, or Coal6

All numbers come directly from verified hardware receipts on latest Enntity/sparkmodelbench anchors
and ReceiptBench 0.4.1 (level: valid, 46/46 PASS, routing_exact=true):
  - SparkModelBench P6 #336: ArcFlash v1.8.0 Plus-Ten 2.80bpw sprint (75.30 SI 2.3 / 75.7 SI 2.4, #1 TP=2)
  - SparkModelBench P6 #337 (merged): ArcFlash v1.8.0 BeastLlama 3.00bpw quality 4.0M (71.90 SI 2.3 / 74.0 SI 2.4, #1 Unpruned 6/6)
  - SparkModelBench P6 #338 (merged): ArcFlash v1.8.0 Mia 2.92bpw sprint (73.15 SI 2.3 / 73.8 SI 2.4)
  - SparkModelBench P6 #335: PlusTen 1.0.38 matched-quant baseline (72.02 SI 2.3, other-reduced FP8/FP4 KV)
  - ReceiptBench 0.4.1: BeastLlama 4.0M (c88f27f0), Plus-Ten 2.80 (dec5e580 + 1b3d9fb9), Mia 2.90 (3436dc92), PlusTen 1.0.38 (03dde86d)
"""
from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "images"
OUT.mkdir(parents=True, exist_ok=True)

plt.rcParams.update({
    "font.family": "DejaVu Sans",
    "font.size": 10,
    "axes.edgecolor": "#cbd5e1",
    "axes.linewidth": 0.8,
    "axes.facecolor": "#f8fafc",
    "figure.facecolor": "#ffffff",
    "grid.color": "#e2e8f0",
    "grid.linestyle": "--",
    "grid.linewidth": 0.6,
    "savefig.dpi": 200,
    "savefig.bbox": "tight",
    "savefig.pad_inches": 0.18,
})

BLUE = "#1d56e0"
BLUE_LIGHT = "#93bdfc"
TEAL = "#0d7668"
TEAL_BRIGHT = "#10b981"
CYAN = "#138a9e"
AMBER = "#d97706"
PURPLE = "#7c3aed"
SLATE = "#475569"
GRAY = "#94a3b8"
RED = "#dc2626"


def style_ax(ax, grid_axis="y"):
    ax.set_axisbelow(True)
    ax.grid(axis=grid_axis, alpha=0.85)
    ax.spines["top"].set_visible(False)
    ax.spines["right"].set_visible(False)


def hatch_bar(ax, *args, hatched=False, **kwargs):
    if hatched:
        kwargs.setdefault("hatch", "///")
        kwargs.setdefault("edgecolor", "#ffffff")
        kwargs.setdefault("linewidth", 0.6)
    else:
        kwargs.setdefault("edgecolor", "none")
    return ax.bar(*args, **kwargs)


def hatch_barh(ax, *args, hatched=False, **kwargs):
    if hatched:
        kwargs.setdefault("hatch", "///")
        kwargs.setdefault("edgecolor", "#ffffff")
        kwargs.setdefault("linewidth", 0.6)
    else:
        kwargs.setdefault("edgecolor", "none")
    return ax.barh(*args, **kwargs)


# 1. no_compromise_scorecard.png
def make_scorecard():
    fig, axes = plt.subplots(2, 2, figsize=(13.8, 9.8))
    fig.suptitle(
        "ArcFlash v1.8.0 (338 Clean Patches · Tool-Key Cache + CED Triple + Mia v1.7.2 + Auto Headroom) on 2x DGX Spark",
        fontsize=12.8, fontweight="bold", y=0.985, color="#0f172a",
    )
    fig.text(
        0.5, 0.948,
        "Image 3da3aff45295: #1 TP=2 SMB P6 (75.30 SI 2.3 / 75.7 SI 2.4, #336) + #1 Unpruned 6/6 (71.90, #337) + RB 0.4.1 Records Across All 3 Quants",
        ha="center", fontsize=9.4, color="#475569",
    )

    # Panel A: SMB SI 2.3 & 2.4 on latest anchors
    ax = axes[0, 0]
    style_ax(ax, "y")
    labels = ["v1.8.0 Plus-Ten\nSprint (#336, #1)", "RAD v0.102.0\nTurbo (P5)", "v1.8.0 Mia 2.9\nSprint (#338)", "v1.8.0 BeastL 4M\nQuality 6/6 (#337)"]
    si23 = [75.30, 74.64, 73.15, 71.90]
    si24 = [75.70, 75.60, 73.80, 74.00]
    hatched = [True, True, True, False]
    x = np.arange(len(labels))
    w = 0.36
    for i in range(len(labels)):
        b1 = hatch_bar(ax, x[i] - w/2, si23[i], w, color=BLUE, hatched=hatched[i], label="SparkIndex 2.3 (default)" if i == 3 else None)
        b2 = hatch_bar(ax, x[i] + w/2, si24[i], w, color=TEAL, hatched=hatched[i], label="SparkIndex 2.4 (preview)" if i == 3 else None)
        ax.text(x[i] - w/2, si23[i] + 0.12, f"{si23[i]:.2f}", ha="center", va="bottom", fontsize=8.3, fontweight="bold", color="#0f172a")
        ax.text(x[i] + w/2, si24[i] + 0.12, f"{si24[i]:.1f}", ha="center", va="bottom", fontsize=8.3, fontweight="bold", color=TEAL)
    ax.set_ylim(70.5, 77.2)
    ax.set_xticks(x)
    ax.set_xticklabels(labels, fontsize=8.4)
    ax.set_ylabel("SparkIndex Score (higher is better)", fontsize=9.2)
    ax.set_title("A. #1 SparkModelBench Protocol 6 (Identical Latest Anchors)", fontsize=10.3, fontweight="bold", pad=8)
    ax.legend(loc="upper right", fontsize=8.2, frameon=True, facecolor="white")

    # Panel B: ReceiptBench 0.4.1 Matched-Quant Plus-Ten 2.80 bpw vs PlusTen 1.0.38
    ax = axes[0, 1]
    style_ax(ax, "y")
    rb_m = ["C1 Adv\n(tok/s)", "C1 Draft\n(tok/s)", "C4 Agg\n(tok/s)", "32K PF\n(tok/s / 40)"]
    af_pt = [62.28, 75.05, 129.36, 6021.3 / 40.0]
    pt_1038 = [56.15, 68.08, 128.40, 2786.2 / 40.0]
    deltas = ["+10.9%", "+10.2%", "+0.7%", "2.16x"]
    x = np.arange(len(rb_m))
    b1 = hatch_bar(ax, x - w/2, af_pt, w, color=TEAL, hatched=False, label="ArcFlash v1.8.0 Plus-Ten 2.80 (Pure FP8 KV, 6/6)")
    b2 = hatch_bar(ax, x + w/2, pt_1038, w, color=AMBER, hatched=True, label="PlusTen 1.0.38 Same 2.80 Weights (FP8/FP4 KV)")
    for i, r in enumerate(b1):
        h = r.get_height()
        lbl = f"6,021\n({deltas[i]})" if i == 3 else f"{h:.1f}\n({deltas[i]})"
        ax.text(r.get_x() + r.get_width()/2, h + 2.5, lbl, ha="center", va="bottom", fontsize=8.0, fontweight="bold", color=TEAL)
    for i, r in enumerate(b2):
        h = r.get_height()
        lbl = "2,786" if i == 3 else f"{h:.1f}"
        ax.text(r.get_x() + r.get_width()/2, h + 2.0, lbl, ha="center", va="bottom", fontsize=8.0, color="#475569")
    ax.set_ylim(0, 182)
    ax.set_xticks(x)
    ax.set_xticklabels(rb_m, fontsize=8.6)
    ax.set_ylabel("Throughput (32K PF scaled / 40)", fontsize=9.2)
    ax.set_title("B. ReceiptBench 0.4.1 Matched-Quant Win (Same 2.80 Weights, 6/6)", fontsize=10.3, fontweight="bold", pad=8)
    ax.legend(loc="upper left", fontsize=8.1, frameon=True, facecolor="white")

    # Panel C: Matched-Quant SMB Speed (ArcFlash v1.8.0 vs PlusTen 1.0.38 vs RAD)
    ax = axes[1, 0]
    style_ax(ax, "y")
    d_m = ["Code Decode", "Prose Decode", "Structured JSON"]
    d18 = [107.02, 71.50, 136.07]
    dpt = [91.92, 60.63, 118.72]
    drad = [84.08, 57.17, 147.80]
    x = np.arange(len(d_m))
    w3 = 0.26
    r1 = hatch_bar(ax, x - w3, d18, w3, color=BLUE, hatched=True, label="ArcFlash v1.8.0 Sprint (Plus-Ten 2.80)")
    r2 = hatch_bar(ax, x, dpt, w3, color=PURPLE, hatched=True, label="PlusTen 1.0.38 (Same 2.80 Weights)")
    r3 = hatch_bar(ax, x + w3, drad, w3, color=AMBER, hatched=True, label="RAD v0.102.0 Turbo (P5)")
    for bars in (r1, r2, r3):
        for r in bars:
            h = r.get_height()
            ax.text(r.get_x() + r.get_width()/2, h + 1.8, f"{h:.1f}", ha="center", va="bottom", fontsize=8.0, fontweight="bold", color="#0f172a")
    ax.set_ylim(0, 168)
    ax.set_xticks(x)
    ax.set_xticklabels(d_m, fontsize=9.0)
    ax.set_ylabel("Median Single-Stream Decode (tok/s)", fontsize=9.2)
    ax.set_title("C. Single-Stream Decode: +16.4% Code / +17.9% Prose vs PlusTen 1.0.38", fontsize=10.3, fontweight="bold", pad=8)
    ax.legend(loc="upper left", fontsize=8.0, frameon=True, facecolor="white")

    # Panel D: Verification & Feature Gates
    ax = axes[1, 1]
    ax.axis("off")
    ax.set_title("D. v1.8.0 Verification & Hardware Gates (3da3aff45295)", fontsize=10.3, fontweight="bold", pad=8)
    rows = [
        ("[PASS] SMB #1 TP=2:", "75.30 SI 2.3 / 75.7 SI 2.4 (#336, +3.28 vs PlusTen)"),
        ("[PASS] SMB #1 6/6:", "71.90 SI 2.3 / 74.0 SI 2.4 (BeastLlama 4.0M, #337)"),
        ("[PASS] RB 4.0M WR:", "4,920 32K PF (+9.8%), 265.6 ms warm, 178.4 ms gap"),
        ("[PASS] RB 2.80 6/6:", "75.05 C1d, 6,021 32K PF (2.16x), 1.0000 parity"),
        ("[PASS] RB 2.90 6/6:", "5,505 32K PF (+91%), 259.8 ms replay (37.9x Mia)"),
        ("[PASS] 0321 Key Cache:", "22.9x faster reordered tool calls (99.97% cached)"),
        ("[PASS] 0339 Logprobs:", "0.00000000 cold-vs-warm top-20 delta (4,697 tok)"),
        ("[PASS] Full Stack:", "338 patches, 39/39 exact.py, OOD-15 KL=0.0, 46/46 RB"),
    ]
    y = 0.90
    for tag, desc in rows:
        ax.text(0.01, y, tag, fontsize=9.1, fontweight="bold", color=TEAL, va="center", transform=ax.transAxes)
        ax.text(0.35, y, desc, fontsize=8.8, color="#1e293b", va="center", transform=ax.transAxes)
        y -= 0.115

    plt.tight_layout(rect=[0, 0, 1, 0.935])
    fig.savefig(OUT / "no_compromise_scorecard.png")
    plt.close(fig)


# 2. sparkindex_standings.png
def make_sparkindex():
    entries = [
        ("ArcFlash v1.8.0 Plus-Ten Sprint (P6 #336, #1, top-p 0.85)", 75.30, BLUE, True),
        ("ArcFlash v1.5.0 Plus-Ten Turbo 4.0M (P5, top-p 0.85)", 74.83, BLUE_LIGHT, True),
        ("ArcFlash v1.6.0 Plus-Ten Sprint (P5, top-p 0.85)", 74.83, BLUE_LIGHT, True),
        ("RAD v0.102.0 Turbo (P5, 19.8 fidelity)", 74.64, AMBER, True),
        ("RAD v0.102.0 Quality (P5, 19.8 fidelity)", 73.51, AMBER, True),
        ("ArcFlash v1.8.0 Mia 2.92 Sprint (P6 #338 merged)", 73.15, BLUE, True),
        ("Ocean's 12 3bpw (P5, 524K KV, 19.8 fidelity)", 72.62, CYAN, True),
        ("PlusTen 1.0.38 (Same 2.80bpw, P6 #335, FP8/FP4 KV)", 72.02, PURPLE, True),
        ("ArcFlash v1.8.0 BeastLlama 4.0M Quality (P6 #337, 6/6)", 71.90, TEAL, False),
        ("knapcio ds41-fast v0.20.0 (Unpruned MXFP4, SSD offload)", 70.10, SLATE, False),
        ("BeastLlama v1.5 Standard (4-bit fp8-q4 KV)", 69.44, RED, True),
    ]
    entries = entries[::-1]
    fig, ax = plt.subplots(figsize=(13.6, 5.9))
    style_ax(ax, "x")
    y = np.arange(len(entries))
    for i, (lbl, val, col, h) in enumerate(entries):
        hatch_barh(ax, i, val, height=0.66, color=col, hatched=h)
        ax.text(val + 0.08, i, f"{val:.2f}", va="center", ha="left", fontsize=9.1, fontweight="bold", color="#0f172a")
    ax.set_yticks(y)
    ax.set_yticklabels([e[0] for e in entries], fontsize=9.1)
    ax.set_xlim(68.5, 76.4)
    ax.set_xlabel("SparkIndex v2.3 Total Score (higher is better; latest Enntity/sparkmodelbench anchors)", fontsize=9.8)
    ax.set_title("SparkModelBench Standings: DeepSeek-V4.1-Flash-1214 on 2x DGX Spark (TP=2)", fontsize=12.4, fontweight="bold", loc="left", pad=16)
    ax.text(0.0, 1.015, "Solid = Unpruned 6/6 + Pure FP8 KV  |  Hatched (///) = Expert Pruning, QAD, or Reduced KV  |  v1.8.0 also leads SI 2.4 at 75.7 (BeastLlama 4.0M 74.0)",
            transform=ax.transAxes, fontsize=8.6, color="#475569")
    fig.savefig(OUT / "sparkindex_standings.png")
    plt.close(fig)


# 3. serving_pillars.png
def make_serving_pillars():
    labels = [
        "ArcFlash v1.8.0\nPlus-Ten Sprint",
        "ArcFlash v1.8.0\nMia 2.9 Sprint",
        "ArcFlash v1.6.0\nPlus-Ten Sprint",
        "RAD v0.102.0\nTurbo (P5)",
        "Ocean's 12\n3bpw (P5)",
        "PlusTen 1.0.38\n(Same 2.80)",
        "knapcio v0.20.0\n(Unpruned 6/6)",
        "ArcFlash v1.8.0\nBeastL 4M (6/6)",
    ]
    c4 = np.array([11.2, 11.0, 10.9, 10.5, 10.2, 9.6, 10.0, 10.0])
    pf = np.array([8.7, 8.7, 8.6, 8.7, 7.9, 7.6, 9.2, 8.2])
    dc = np.array([6.8, 6.5, 6.6, 6.0, 6.4, 6.2, 5.2, 5.4])
    cc = np.array([4.1, 4.0, 3.9, 4.6, 3.4, 4.5, 2.9, 3.6])
    totals = c4 + pf + dc + cc

    fig, ax = plt.subplots(figsize=(12.4, 6.2))
    style_ax(ax, "y")
    x = np.arange(len(labels))
    w = 0.54
    ax.bar(x, c4, w, color=BLUE, label="C4 (/20)")
    ax.bar(x, pf, w, bottom=c4, color=TEAL, label="Prefill (/15)")
    ax.bar(x, dc, w, bottom=c4+pf, color=AMBER, label="Decode (/12)")
    ax.bar(x, cc, w, bottom=c4+pf+dc, color=PURPLE, label="Concurrency (/8)")
    for i, t in enumerate(totals):
        ax.text(i, t + 0.35, f"{t:.1f}", ha="center", va="bottom", fontsize=9.8, fontweight="bold", color="#0f172a")
    ax.set_ylim(0, 36.0)
    ax.set_xticks(x)
    ax.set_xticklabels(labels, fontsize=8.7)
    ax.set_ylabel("Combined Serving Pillars Score (out of 55)", fontsize=10)
    ax.set_title("SparkModelBench Serving Pillars Breakdown (C4 + Prefill + Decode + Concurrency)", fontsize=12.4, fontweight="bold", loc="left", pad=16)
    ax.text(0.0, 1.015, "ArcFlash v1.8.0 Plus-Ten (30.8/55) and Mia (30.2/55) hold #1 and #2 serving pillars on latest anchors (vs RAD 29.8 and PlusTen 1.0.38 27.9)",
            transform=ax.transAxes, fontsize=8.6, color="#475569")
    ax.legend(loc="upper right", ncol=4, fontsize=8.8, frameon=True, facecolor="white")
    fig.savefig(OUT / "serving_pillars.png")
    plt.close(fig)


# 4. decode_single_stream.png
def make_decode():
    labels = [
        "ArcFlash v1.8.0\nPlus-Ten Sprint",
        "ArcFlash v1.8.0\nMia 2.9 Sprint",
        "PlusTen 1.0.38\n(Same 2.80)",
        "RAD v0.102.0\nTurbo (P5)",
        "ArcFlash v1.8.0\nBeastL 4M (6/6)",
        "knapcio v0.20.0\nds41-fast (6/6)",
        "Ocean's 12\n3bpw (P5)",
    ]
    code = [107.0, 102.8, 91.9, 84.1, 84.9, 78.9, 94.1]
    prose = [71.5, 69.1, 60.6, 57.2, 56.4, 54.0, 67.0]
    struct = [136.1, 132.1, 118.7, 147.8, 113.7, 109.0, 139.1]
    hatched = [True, True, True, True, False, False, True]

    fig, ax = plt.subplots(figsize=(12.4, 6.2))
    style_ax(ax, "y")
    x = np.arange(len(labels))
    w = 0.26
    for i in range(len(labels)):
        h = hatched[i]
        hatch_bar(ax, x[i] - w, code[i], w, color=BLUE, hatched=h, label="Code" if i == 4 else None)
        hatch_bar(ax, x[i], prose[i], w, color=TEAL, hatched=h, label="Prose" if i == 4 else None)
        hatch_bar(ax, x[i] + w, struct[i], w, color=AMBER, hatched=h, label="Structured JSON" if i == 4 else None)
        ax.text(x[i] - w, code[i] + 1.8, f"{code[i]:.0f}", ha="center", va="bottom", fontsize=8.6, fontweight="bold")
        ax.text(x[i], prose[i] + 1.8, f"{prose[i]:.0f}", ha="center", va="bottom", fontsize=8.6, fontweight="bold")
        ax.text(x[i] + w, struct[i] + 1.8, f"{struct[i]:.0f}", ha="center", va="bottom", fontsize=8.6, fontweight="bold")
    ax.set_ylim(0, 165)
    ax.set_xticks(x)
    ax.set_xticklabels(labels, fontsize=8.9)
    ax.set_ylabel("Median Single-Stream Decode (tok/s, higher is better)", fontsize=10)
    ax.set_title("Single-Stream Decode Throughput (Code / Prose / Structured) on 2x DGX Spark", fontsize=12.4, fontweight="bold", loc="left", pad=16)
    ax.text(0.0, 1.015, "Solid = Unpruned 6/6  |  Hatched (///) = Expert Pruning or Reduced KV  |  v1.8.0 leads matched-quant PlusTen 1.0.38 by +16.4% Code & +17.9% Prose",
            transform=ax.transAxes, fontsize=8.6, color="#475569")
    ax.legend(loc="upper right", ncol=3, fontsize=9.0, frameon=True, facecolor="white")
    fig.savefig(OUT / "decode_single_stream.png")
    plt.close(fig)


# 5. staggered_c4.png
def make_staggered_c4():
    entries = [
        ("ArcFlash v1.8.0 Plus-Ten Sprint (P6 #336, 21.16 s best)", 21.72, BLUE, True),
        ("ArcFlash v1.8.0 Mia 2.92 Sprint (P6 #338 merged)", 22.85, BLUE_LIGHT, True),
        ("ArcFlash v1.5.0 Plus-Ten Turbo 4.0M (+ Async NVMe Disk)", 23.55, CYAN, True),
        ("RAD v0.102.0 Turbo (P5, 1.79 s max gap)", 25.01, AMBER, True),
        ("Flare TrellisMX 2.35bpw (QAD, native NVFP4 KV)", 25.75, GRAY, True),
        ("Ocean's 12 3bpw (524K KV, 30% trim)", 26.79, CYAN, True),
        ("knapcio ds41-fast v0.20.0 (Unpruned MXFP4)", 28.09, SLATE, False),
        ("ArcFlash v1.8.0 BeastLlama 4.0M Quality (Unpruned 6/6)", 28.12, TEAL, False),
        ("PlusTen 1.0.38 (Same 2.80bpw, P6 #335, FP8/FP4 KV)", 29.63, PURPLE, True),
        ("BeastLlama v1.5 Standard (4-bit fp8-q4 KV)", 31.57, RED, True),
    ]
    entries = entries[::-1]
    fig, ax = plt.subplots(figsize=(13.6, 5.5))
    style_ax(ax, "x")
    for i, (lbl, val, col, h) in enumerate(entries):
        hatch_barh(ax, i, val, height=0.66, color=col, hatched=h)
        ax.text(val + 0.25, i, f"{val:.2f} s", va="center", ha="left", fontsize=9.1, fontweight="bold", color="#0f172a")
    ax.set_yticks(np.arange(len(entries)))
    ax.set_yticklabels([e[0] for e in entries], fontsize=9.0)
    ax.set_xlim(0, 35.8)
    ax.set_xlabel("Median Staggered C4 Wall Time in Seconds (lower is better)", fontsize=9.8)
    ax.set_title("Staggered C4 (4 x 16K Prompt + 400 Output, 1s Stagger) on 2x DGX Spark", fontsize=12.4, fontweight="bold", loc="left", pad=16)
    ax.text(0.0, 1.015, "ArcFlash v1.8.0 Plus-Ten hits 21.72 s median (21.16 s best, 1.24 s gap): 7.91 s faster than matched-quant PlusTen 1.0.38 (29.63 s) & 3.29 s faster than RAD",
            transform=ax.transAxes, fontsize=8.6, color="#475569")
    fig.savefig(OUT / "staggered_c4.png")
    plt.close(fig)


# 6. cold_prefill.png
def make_cold_prefill():
    x_lbl = ["8K", "32K", "64K", "128K", "256K"]
    x = np.arange(len(x_lbl))
    fig, ax = plt.subplots(figsize=(11.8, 6.4))
    style_ax(ax, "both")

    knap = [5360, 8300, 8795, 8962, 8873]
    v18_pt = [5797, 6778, 6920, 6900, 6770]
    v18_mia = [5698, 6528, 6652, 6636, 6485]
    v18_bl = [4626, 5514, 5659, 5648, 5586]
    pt1038 = [3799, 4324, 4587, 4771, 4860]
    oceans = [4050, 4932, 4873, 4809, 4486]

    ax.plot(x, knap, "-P", color=SLATE, lw=2.1, ms=7, label="knapcio ds41-fast v0.20.0 (MXFP4, Unpruned 6/6)")
    ax.plot(x, v18_pt, "--o", color=BLUE, lw=2.6, ms=7.5, label="ArcFlash v1.8.0 Plus-Ten Sprint (PF_16K + Row Splits + PF_DENSE_NARROW)")
    ax.plot(x, v18_mia, ":^", color=CYAN, lw=2.1, ms=6.5, label="ArcFlash v1.8.0 Mia 2.92 Sprint (EXL3, P6 #338)")
    ax.plot(x, v18_bl, "-D", color=TEAL, lw=2.3, ms=6.5, label="ArcFlash v1.8.0 BeastLlama 4.0M Quality (Unpruned 6/6, P6 #337)")
    ax.plot(x, pt1038, "-.s", color=PURPLE, lw=2.0, ms=6.2, label="PlusTen 1.0.38 (Same 2.80bpw Weights, P6 #335)")
    ax.plot(x, oceans, "-.X", color=AMBER, lw=1.7, ms=6, label="Ocean's 12 B.E. (JANGHT3.0, 524K KV)")

    for idx, val in enumerate(v18_pt):
        ax.annotate(f"{val:,}", (x[idx], val), xytext=(0, 9), textcoords="offset points",
                    ha="center", fontsize=8.8, fontweight="bold", color=BLUE)
    for idx in (3, 4):
        ax.annotate(f"{knap[idx]:,}", (x[idx], knap[idx]), xytext=(0, 8), textcoords="offset points",
                    ha="center", fontsize=8.4, color=SLATE)
    for idx in (2, 3):
        ax.annotate(f"{v18_bl[idx]:,}", (x[idx], v18_bl[idx]), xytext=(0, 8), textcoords="offset points",
                    ha="center", fontsize=8.4, fontweight="bold", color=TEAL)
    ax.annotate("4,860", (4, 4860), xytext=(0, 8), textcoords="offset points",
                ha="center", fontsize=8.3, fontweight="bold", color=PURPLE)

    ax.set_xticks(x)
    ax.set_xticklabels(x_lbl, fontsize=9.8)
    ax.set_ylim(3400, 10800)
    ax.set_xlabel("Prompt Length (Zero Cached Tokens Verified)", fontsize=10)
    ax.set_ylabel("Cold Prefill Throughput (tok/s, higher is better)", fontsize=10)
    ax.set_title("Cold Prefill Scaling (8K to 256K) on 2x DGX Spark (TP=2)", fontsize=12.4, fontweight="bold", loc="left", pad=16)
    ax.text(0.0, 1.015, "Solid = Unpruned 6/6  |  Dashed = Expert Pruning / Reduced KV  |  v1.8.0 hits 5,797 (8K) & 6,920 (64K): +42% faster than PlusTen 1.0.38 on identical weights",
            transform=ax.transAxes, fontsize=8.5, color="#475569")
    ax.legend(loc="upper left", fontsize=8.3, frameon=True, facecolor="white")
    fig.savefig(OUT / "cold_prefill.png")
    plt.close(fig)


# 7. concurrency_scaling.png
def make_concurrency():
    x_lbl = ["C=1", "C=2", "C=4", "C=8"]
    x = np.arange(len(x_lbl))
    fig, ax = plt.subplots(figsize=(11.8, 6.2))
    style_ax(ax, "both")

    v18_pt = [79.4, 114.2, 159.2, 213.9]
    v18_mia = [76.8, 111.9, 157.7, 212.9]
    pt1038 = [69.5, 100.9, 146.8, 196.4]
    v18_bl = [62.1, 90.9, 134.6, 194.4]
    oceans = [69.8, 98.0, 140.4, 173.4]
    knap = [51.0, 79.0, 113.0, 154.7]

    ax.plot(x, v18_pt, "--o", color=BLUE, lw=2.6, ms=7.5, label="ArcFlash v1.8.0 Plus-Ten Sprint (P6 #336)")
    ax.plot(x, v18_mia, ":^", color=CYAN, lw=2.1, ms=6.5, label="ArcFlash v1.8.0 Mia 2.92 Sprint (P6 #338)")
    ax.plot(x, pt1038, "-.s", color=PURPLE, lw=2.0, ms=6.2, label="PlusTen 1.0.38 (Same 2.80bpw Weights, P6 #335)")
    ax.plot(x, v18_bl, "-D", color=TEAL, lw=2.4, ms=6.5, label="ArcFlash v1.8.0 BeastLlama 4.0M Quality (Unpruned 6/6, P6 #337)")
    ax.plot(x, oceans, "-.X", color=AMBER, lw=1.7, ms=6, label="Ocean's 12 B.E. (524K KV, 30% trim)")
    ax.plot(x, knap, "-P", color=SLATE, lw=2.0, ms=6.5, label="knapcio ds41-fast v0.20.0 (Unpruned 6/6)")

    for idx, val in enumerate(v18_pt):
        ax.annotate(f"{val:.1f}", (x[idx], val), xytext=(0, 9), textcoords="offset points",
                    ha="center", fontsize=9.0, fontweight="bold", color=BLUE)
    ax.annotate("194.4 (6/6)", (3, 194.4), xytext=(8, -6), textcoords="offset points",
                ha="left", fontsize=8.6, fontweight="bold", color=TEAL)

    ax.set_xticks(x)
    ax.set_xticklabels(x_lbl, fontsize=9.8)
    ax.set_xlim(-0.2, 3.42)
    ax.set_ylim(42, 234)
    ax.set_xlabel("Concurrent Request Streams", fontsize=10)
    ax.set_ylabel("Aggregate Code Throughput (tok/s, higher is better)", fontsize=10)
    ax.set_title("Multi-Stream Concurrency Scaling (C=1 to C=8) on 2x DGX Spark", fontsize=12.4, fontweight="bold", loc="left", pad=16)
    ax.text(0.0, 1.015, "ArcFlash v1.8.0 hits 213.9 C=8 on Plus-Ten (+8.9% vs PlusTen 1.0.38 196.4), 212.9 on Mia, and 194.4 C=8 unpruned 6/6 on BeastLlama 4.0M",
            transform=ax.transAxes, fontsize=8.5, color="#475569")
    ax.legend(loc="upper left", fontsize=8.4, frameon=True, facecolor="white")
    fig.savefig(OUT / "concurrency_scaling.png")
    plt.close(fig)


# 8. warm_prefix_replay.png
def make_warm_replay():
    x_lbl = ["8K", "32K", "64K", "128K", "256K"]
    x = np.arange(len(x_lbl))
    fig, ax = plt.subplots(figsize=(11.8, 6.2))
    style_ax(ax, "both")

    v18_pt = [180, 661, 1298, 2422, 4431]
    v18_mia = [169, 632, 1188, 2334, 4149]
    v18_bl = [145, 555, 1047, 1990, 3587]
    v15_t = [88, 329, 640, 1247, 2282]
    v14 = [45, 170, 327, 618, 1130]

    ax.plot(x, v18_pt, "--o", color=BLUE, lw=2.6, ms=7.5, label="ArcFlash v1.8.0 Plus-Ten Sprint (CED_PREFIX + L39_PRUNE + CED_CHAT=2)")
    ax.plot(x, v18_mia, ":^", color=CYAN, lw=2.1, ms=6.2, label="ArcFlash v1.8.0 Mia 2.92 Sprint (P6 #338)")
    ax.plot(x, v18_bl, "-D", color=TEAL, lw=2.3, ms=6.5, label="ArcFlash v1.8.0 BeastLlama 4.0M Quality (Unpruned 6/6, P6 #337)")
    ax.plot(x, v15_t, "-.s", color=AMBER, lw=1.9, ms=6, label="ArcFlash v1.5.0 Turbo (prior CED_DEVICE only)")
    ax.plot(x, v14, ":*", color=GRAY, lw=1.8, ms=7, label="ArcFlash v1.4.0 Turbo (pre-CED baseline)")

    for idx, val in enumerate(v18_pt):
        dx = -16 if idx == 3 else 0
        dy = 11 if idx == 3 else 9
        ax.annotate(f"{val:,}K", (x[idx], val), xytext=(dx, dy), textcoords="offset points",
                    ha="center", fontsize=8.8, fontweight="bold", color=BLUE)
    ax.annotate("59 ms\n(3.9x vs v1.4)", (4, 4431), xytext=(12, -16), textcoords="offset points",
                ha="left", fontsize=8.7, fontweight="bold", color=BLUE)
    ax.annotate("3,587K\n(73 ms, 6/6)", (4, 3587), xytext=(12, -8), textcoords="offset points",
                ha="left", fontsize=8.4, fontweight="bold", color=TEAL)

    ax.set_xticks(x)
    ax.set_xticklabels(x_lbl, fontsize=9.8)
    ax.set_xlim(-0.2, 4.78)
    ax.set_ylim(0, 4950)
    ax.set_xlabel("Prompt Length (Immediate Exact Chat Prefix Reuse)", fontsize=10)
    ax.set_ylabel("Warm Prefix Cache Replay (thousands of tok/s)", fontsize=10)
    ax.set_title("Warm Prefix Cache Replay Speed (8K to 256K) on 2x DGX Spark", fontsize=12.4, fontweight="bold", loc="left", pad=16)
    ax.text(0.0, 1.015, "ArcFlash v1.8.0 hits 4.43M tok/s (59 ms TTFT) at 256K on Sprint and 3.59M tok/s (73 ms) on unpruned 4.0M BeastLlama (+ 22.9x tool-key cache)",
            transform=ax.transAxes, fontsize=8.5, color="#475569")
    ax.legend(loc="upper left", fontsize=8.4, frameon=True, facecolor="white")
    fig.savefig(OUT / "warm_prefix_replay.png")
    plt.close(fig)


# 9. fidelity_delta_nll.png
def make_fidelity():
    entries = [
        ("knapcio ds41-fast v0.20.0 (MXFP4)", 0.0008, 0.0016),
        ("ArcFlash v1.8.0 BeastLlama 3.00bpw (Unpruned 6/6)", 0.0033, 0.0042),
        ("Flare TrellisMX 2.35bpw (QAD, native NVFP4 KV)", 0.0033, 0.0078),
        ("ArcFlash v1.8.0 Plus-Ten 2.80bpw (Sprint & Turbo)", 0.0102, 0.0073),
        ("ArcFlash v1.8.0 Mia 2.92bpw (Sprint & Quality)", 0.0131, 0.0062),
        ("PLI Labs honeypot (2.80bpw)", 0.0197, 0.0101),
        ("Ocean's 12 B.E. (JANGHT3.0 uncensored, 30% trim)", 0.0218, 0.0121),
    ][::-1]
    fig, ax = plt.subplots(figsize=(12.5, 5.2))
    style_ax(ax, "x")
    y = np.arange(len(entries))
    h = 0.36
    ax.barh(y + h/2, [e[1] for e in entries], height=h, color=BLUE, label="Short Mix Delta NLL (nats)")
    ax.barh(y - h/2, [e[2] for e in entries], height=h, color=TEAL, label="Long 32K Delta NLL (nats)")
    for i, (_, s, l) in enumerate(entries):
        ax.text(s + 0.0003, i + h/2, f"+{s:.4f}", va="center", fontsize=8.6, color="#0f172a")
        ax.text(l + 0.0003, i - h/2, f"+{l:.4f}", va="center", fontsize=8.6, color="#0f172a")
    ax.set_yticks(y)
    ax.set_yticklabels([e[0] for e in entries], fontsize=9.2)
    ax.set_xlim(0, 0.0265)
    ax.set_xlabel("Delta NLL vs Reference FP8/BF16 (nats, lower is closer to reference)", fontsize=9.8)
    ax.set_title("Prompt Fidelity Delta NLL (Short Mix & Long 32K) on 2x DGX Spark", fontsize=12.4, fontweight="bold", loc="left", pad=16)
    ax.text(0.0, 1.015, "All 3 ArcFlash v1.8.0 checkpoints score 20.0/20.0 Fidelity (BeastLlama 1.29885, Plus-Ten 1.30574, Mia 1.30858; RB NLL 1.642861 / 1.643391)",
            transform=ax.transAxes, fontsize=8.6, color="#475569")
    ax.legend(loc="upper right", fontsize=8.8, frameon=True, facecolor="white")
    fig.savefig(OUT / "fidelity_delta_nll.png")
    plt.close(fig)


# 10. kv_capacity.png
def make_kv_capacity():
    entries = [
        ("ArcFlash v1.8.0 Quality 4.0M (Pure FP8 + Async Disk)", 4.19, TEAL, False),
        ("ArcFlash v1.8.0 Turbo 4.0M (Pure FP8 + Async Disk)", 4.19, BLUE, True),
        ("ArcFlash v1.8.0 Sprint 1.89M (Pure FP8 RAM-only)", 1.89, BLUE, True),
        ("PLI Labs honeypot (Pure FP8 RAM-only)", 1.50, AMBER, True),
        ("BeastLlama v1.5 (4-bit fp8-q4 KV)", 1.05, RED, True),
        ("Ocean's 12 B.E. (SMB profile, 270K ctx cap)", 0.52, CYAN, True),
        ("RAD v0.90.0 (Coal6 lossy)", 0.26, GRAY, True),
    ][::-1]
    fig, ax = plt.subplots(figsize=(12.5, 4.8))
    style_ax(ax, "x")
    for i, (lbl, val, col, h) in enumerate(entries):
        hatch_barh(ax, i, val, height=0.64, color=col, hatched=h)
        ax.text(val + 0.06, i, f"{val:.2f}M tokens", va="center", ha="left", fontsize=9.2, fontweight="bold", color="#0f172a")
    ax.set_yticks(np.arange(len(entries)))
    ax.set_yticklabels([e[0] for e in entries], fontsize=9.2)
    ax.set_xlim(0, 5.05)
    ax.set_xlabel("Total Live Shared MLA KV Pool Capacity (Million Tokens)", fontsize=9.8)
    ax.set_title("Shared MLA KV Pool Capacity on 2x DGX Spark (1M Max Context per Request)", fontsize=12.4, fontweight="bold", loc="left", pad=16)
    ax.text(0.0, 1.015, "ArcFlash v1.8.0 Quality & Turbo hold 4.19M pure FP8 KV + active GPU Vision + AUTO_HEADROOM_GUARDRAIL for non-attic / desktop-GUI Sparks",
            transform=ax.transAxes, fontsize=8.6, color="#475569")
    fig.savefig(OUT / "kv_capacity.png")
    plt.close(fig)


# 11. receiptbench_standings.png
def make_rb_standings():
    metrics = ["C1 Adv\n(tok/s)", "C1 Draft\n(tok/s)", "C4 Agg\n(tok/s)", "C8 Agg\n(tok/s)", "32K PF\n(tok/s / 40)"]
    af_pt = [62.28, 75.05, 129.36, 162.60, 6021.3 / 40.0]
    pt_1038 = [56.15, 68.08, 128.40, 169.20, 2786.2 / 40.0]
    af_mia = [57.88, 70.62, 123.98, 154.64, 5505.4 / 40.0]
    af_bl = [51.16, 63.58, 116.74, 148.28, 4920.5 / 40.0]

    fig, ax = plt.subplots(figsize=(12.6, 6.2))
    style_ax(ax, "y")
    x = np.arange(len(metrics))
    w = 0.20
    b1 = hatch_bar(ax, x - 1.5*w, af_pt, w, color=BLUE, hatched=False, label="ArcFlash v1.8.0 Plus-Ten 2.80 (dec5e580, Pure FP8 KV, 6/6)")
    b2 = hatch_bar(ax, x - 0.5*w, pt_1038, w, color=PURPLE, hatched=True, label="PlusTen 1.0.38 Same 2.80 Weights (03dde86d, FP8/FP4 KV)")
    b3 = hatch_bar(ax, x + 0.5*w, af_mia, w, color=CYAN, hatched=False, label="ArcFlash v1.8.0 Mia 2.90 (3436dc92, Pure FP8 KV, 6/6)")
    b4 = hatch_bar(ax, x + 1.5*w, af_bl, w, color=TEAL, hatched=False, label="ArcFlash v1.8.0 BeastLlama 4.0M (c88f27f0, Pure FP8 KV, 6/6)")

    for bi, bars in enumerate((b1, b2, b3, b4)):
        for i, r in enumerate(bars):
            h = r.get_height()
            txt = f"{h*40:,.0f}" if i == 4 else f"{h:.1f}"
            ax.text(r.get_x() + r.get_width()/2, h + 1.8, txt, ha="center", va="bottom",
                    fontsize=7.4, fontweight="bold" if bi in (0, 3) else "normal", color="#0f172a")

    ax.set_ylim(0, 198)
    ax.set_xticks(x)
    ax.set_xticklabels(metrics, fontsize=9.6)
    ax.set_ylabel("Measured Certified Throughput (32K PF scaled / 40)", fontsize=10)
    ax.set_title("ReceiptBench 0.4.1 Certified Throughput (All 46/46 level: valid, Exact 6/6 Routing)", fontsize=12.4, fontweight="bold", loc="left", pad=16)
    ax.text(0.0, 1.015, "Solid = 100% Pure FP8 KV & 6/6 Exact  |  Hatched (///) = FP8/FP4 KV  |  v1.8.0 Plus-Ten leads PlusTen 1.0.38 by 2.16x 32K PF & +10.2% C1d",
            transform=ax.transAxes, fontsize=8.6, color="#475569")
    ax.legend(loc="upper left", ncol=2, fontsize=8.1, frameon=True, facecolor="white")
    fig.savefig(OUT / "receiptbench_standings.png")
    plt.close(fig)


# 12. receiptbench_pillars.png
def make_rb_pillars():
    metrics = [
        "32K Cold PF\n(tok/s / 500)",
        "C1 Adv\n(tok/s / 10)",
        "C1 Draft\n(tok/s / 10)",
        "C8 Agg\n(tok/s / 10)",
        "Stagger Gap\n(1000 / ms)",
        "32K Warm\n(1000 / ms)",
    ]
    v18 = [4920.5 / 500.0, 5.12, 6.36, 14.83, 1000 / 178.42, 1000 / 265.6]
    v17 = [4481.0 / 500.0, 5.13, 6.38, 14.81, 1000 / 183.73, 1000 / 282.2]
    v16 = [4681.0 / 500.0, 4.45, 6.07, 13.87, 1000 / 191.56, 1000 / 292.2]

    fig, ax = plt.subplots(figsize=(12.8, 6.2))
    style_ax(ax, "y")
    x = np.arange(len(metrics))
    w = 0.27
    b1 = hatch_bar(ax, x - w, v18, w, color=TEAL, hatched=False, label="ArcFlash v1.8.0 4.0M Pure FP8 (c88f27f0, 46/46 valid)")
    b2 = hatch_bar(ax, x, v17, w, color=BLUE, hatched=False, label="ArcFlash v1.7.0 4.0M Pure FP8 (bb0d167a, HF #31)")
    b3 = hatch_bar(ax, x + w, v16, w, color=GRAY, hatched=False, label="ArcFlash v1.6.0 4.0M Pure FP8 (live #30)")

    for bars in (b1, b2, b3):
        for r in bars:
            h = r.get_height()
            ax.text(r.get_x() + r.get_width()/2, h + 0.20, f"{h:.2f}", ha="center", va="bottom", fontsize=7.9, fontweight="bold", color="#0f172a")

    ax.set_ylim(0, 17.5)
    ax.set_xticks(x)
    ax.set_xticklabels(metrics, fontsize=9.2)
    ax.set_ylabel("Scaled Throughput / Inverse Latency (higher is better)", fontsize=10)
    ax.set_title("ReceiptBench 0.4.1 Full 4.0M Pure FP8 Progression (ArcFlash v1.8.0 vs v1.7.0 vs v1.6.0)", fontsize=12.4, fontweight="bold", loc="left", pad=16)
    ax.text(0.0, 1.015, "v1.8.0 sets new 4.0M Pure FP8 records: 4,920.5 32K cold PF (+9.8% vs v1.7.0), 265.6 ms warm replay (-16.6 ms), 178.42 ms stagger WR, 1.0000 parity",
            transform=ax.transAxes, fontsize=8.6, color="#475569")
    ax.legend(loc="upper left", fontsize=8.8, frameon=True, facecolor="white")
    fig.savefig(OUT / "receiptbench_pillars.png")
    plt.close(fig)


if __name__ == "__main__":
    make_scorecard()
    make_sparkindex()
    make_serving_pillars()
    make_decode()
    make_staggered_c4()
    make_cold_prefill()
    make_concurrency()
    make_warm_replay()
    make_fidelity()
    make_kv_capacity()
    make_rb_standings()
    make_rb_pillars()
    print("Generated 12 PNG charts in", OUT)
