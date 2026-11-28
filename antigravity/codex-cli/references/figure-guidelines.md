# Codex-Generated Figure Guidelines

Follow these standards whenever invoking `codex-cli` (`-Mode Illustrate`) to generate mathematical diagrams, signal-flow charts, or neural-operator architecture figures for Markdown or `.docx` guides.

## 1. Canvas & Export Quality

- **Resolution**: Target `1800px` to `2400px` width (for example, `2200x1200` or `2200x1350`) exported at `300 DPI` PNG (`dpi=(300, 300)`).
- **Safe Margins**: Leave at least `50px–70px` padding on all four borders so shadows, axis ticks, and arrows never clip at canvas edges.
- **Reproducible Generator**: Prefer writing a standalone Python plotting script (using `PIL` / `Pillow`, `matplotlib`, `numpy`) inside the target folder or `figures/` directory and executing it so figures can be tweaked cleanly in follow-up passes.

## 2. Typography & CJK / Math Font Fallbacks

Always test/fallback fonts gracefully inside the script so Chinese labels, superscripts/subscripts, and arrows render cleanly without missing glyphs:

| OS | Regular CJK | Bold CJK | Monospace / Math Formula |
| :--- | :--- | :--- | :--- |
| Windows | `C:/Windows/Fonts/msyh.ttc` | `C:/Windows/Fonts/msyhbd.ttc` | `C:/Windows/Fonts/consola.ttf` |
| macOS | `/System/Library/Fonts/PingFang.ttc` | `/System/Library/Fonts/PingFang.ttc` | `/System/Library/Fonts/Menlo.ttc` |
| Linux | `NotoSansCJK-Regular.ttc` | `NotoSansCJK-Bold.ttc` | `DejaVuSansMono.ttf` |

- Font sizes at `2200px` canvas width:
  - Main title: `44–52 pt` (Bold)
  - Subtitle / section header: `26–32 pt`
  - Formula / box labels: `22–28 pt`
  - Small annotations: `>= 20 pt` (never smaller than `18 pt` at 2200px width)

## 3. High-Contrast Light Palette

- Background: Pure white `#FFFFFF` with subtle card background `#F8FAFC`
- Primary Ink: Deep slate `#0F172A`, Secondary Muted Ink: `#475569`
- Role Colors (keep consistent across every figure in one document):
  - **Even terms / Primary Signal / Blue**: Stroke `#2563EB`, Fill `#EFF6FF`
  - **Odd terms / Twiddle / Orange**: Stroke `#EA580C`, Fill `#FFF7ED`
  - **Result / Orthogonal Self-Term / Emerald**: Stroke `#059669`, Fill `#ECFDF5`
  - **Complex Rotation / Euler / Purple**: Stroke `#7C3AED`, Fill `#F5F3FF`
  - **Cancellation / Negative / Costly DFT / Red**: Stroke `#DC2626`, Fill `#FEF2F2`

## 4. Visual QA Checklist (After Generation)

Before referencing generated images in `.md` or `.docx`:
1. Open every image (e.g., via `read_file`).
2. Verify no text overlaps box borders, adjacent curves, or arrows.
3. Verify every Unicode/math symbol (`θ`, `π`, `Σ`, `⟹`, `×`, `·`, subscripts) rendered properly (no `□` tofu glyph).
4. Cross-check every concrete example number (vectors, inner products, complex signs `-i` vs `+i`, DFT/FFT outputs) against the accompanying text.
