#!/usr/bin/env python3
"""
Генератор интерактивной темной HTML-витрины: Nim (CoreX/AlgX, --mm:orc) vs Rust.
Выходной файл: showcase.html (автономный, без интернета).
"""

from pathlib import Path

HTML_TEMPLATE = """<!DOCTYPE html>
<html lang="ru">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Nim CoreX vs Rust Showcase (--mm:orc)</title>
  <style>
    :root {
      --bg: #090a0f;
      --card: #12141c;
      --card-border: #1f2330;
      --text: #e6edf3;
      --muted: #8b949e;
      --accent-nim: #f3b544;
      --accent-rust: #f74c00;
      --accent-hashbrown: #ff7b54;
      --success: #2ea043;
      --code-bg: #0d1117;
      --font-mono: 'JetBrains Mono', 'Fira Code', 'SF Mono', Consolas, monospace;
      --font-ui: -apple-system, BlinkMacSystemFont, 'SF Pro Text', Inter, sans-serif;
    }
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      background: var(--bg);
      color: var(--text);
      font-family: var(--font-ui);
      padding: 32px 20px;
      line-height: 1.5;
    }
    .container { max-width: 1200px; margin: 0 auto; display: flex; flex-direction: column; gap: 28px; }

    /* Header */
    header {
      display: flex;
      justify-content: space-between;
      align-items: flex-end;
      flex-wrap: wrap;
      gap: 12px;
      border-bottom: 1px solid var(--card-border);
      padding-bottom: 20px;
    }
    h1 { font-size: 24px; font-weight: 600; letter-spacing: -0.5px; }
    .badge {
      font-family: var(--font-mono);
      font-size: 12px;
      color: var(--muted);
      background: var(--card);
      padding: 4px 10px;
      border-radius: 6px;
      border: 1px solid var(--card-border);
    }

    /* KPI Grid */
    .kpi-grid {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(240px, 1fr));
      gap: 16px;
    }
    .kpi-card {
      background: var(--card);
      border: 1px solid var(--card-border);
      border-radius: 10px;
      padding: 18px 20px;
    }
    .kpi-title { font-size: 12px; color: var(--muted); text-transform: uppercase; letter-spacing: 0.5px; }
    .kpi-value { font-size: 28px; font-weight: 700; margin: 8px 0; font-family: var(--font-mono); }
    .kpi-val-nim { color: var(--accent-nim); }
    .kpi-val-rust { color: var(--accent-rust); }
    .kpi-diff { font-size: 13px; color: var(--success); font-weight: 500; }
    .kpi-note { font-size: 13px; color: var(--muted); font-weight: 500; }

    /* Chart & Table Section */
    .panel {
      background: var(--card);
      border: 1px solid var(--card-border);
      border-radius: 10px;
      padding: 24px;
    }
    .panel-header {
      font-size: 16px;
      font-weight: 600;
      margin-bottom: 16px;
      display: flex;
      justify-content: space-between;
      align-items: center;
      flex-wrap: wrap;
      gap: 8px;
    }
    .chart-container { display: flex; flex-direction: column; gap: 18px; }
    .chart-group { display: flex; flex-direction: column; gap: 8px; padding-bottom: 14px; border-bottom: 1px solid #181c27; }
    .chart-group:last-child { border-bottom: none; padding-bottom: 0; }
    .chart-group-title { font-size: 13px; font-weight: 600; color: var(--text); }
    .chart-row { display: flex; flex-direction: column; gap: 5px; }
    .chart-label { display: flex; justify-content: space-between; font-size: 12.5px; font-family: var(--font-mono); color: var(--muted); }
    .chart-bar-bg {
      background: #181c27;
      height: 24px;
      border-radius: 6px;
      overflow: hidden;
      display: flex;
    }
    .chart-bar {
      height: 100%;
      display: flex;
      align-items: center;
      padding-left: 10px;
      font-size: 12px;
      font-weight: 600;
      font-family: var(--font-mono);
      color: #000;
      white-space: nowrap;
      transition: width 0.8s cubic-bezier(0.16, 1, 0.3, 1);
    }
    .bar-nim { background: var(--accent-nim); }
    .bar-rust { background: var(--accent-rust); color: #fff; }
    .bar-hashbrown { background: var(--accent-hashbrown); color: #fff; }

    /* Table */
    .table-wrap { overflow-x: auto; }
    table { width: 100%; border-collapse: collapse; font-size: 13px; }
    th, td { padding: 10px 12px; text-align: left; border-bottom: 1px solid var(--card-border); }
    th { color: var(--muted); font-weight: 600; font-size: 12px; text-transform: uppercase; letter-spacing: 0.4px; }
    td.num, th.num { text-align: right; font-family: var(--font-mono); }
    .win { color: var(--accent-nim); font-weight: 600; }
    .win-rust { color: var(--accent-rust); font-weight: 600; }

    /* Code Comparison Side-by-Side */
    .code-grid {
      display: grid;
      grid-template-columns: 1fr 1fr;
      gap: 16px;
    }
    @media (max-width: 850px) { .code-grid { grid-template-columns: 1fr; } }
    .code-box {
      background: var(--code-bg);
      border: 1px solid var(--card-border);
      border-radius: 8px;
      overflow: hidden;
      display: flex;
      flex-direction: column;
    }
    .code-topbar {
      display: flex;
      justify-content: space-between;
      padding: 10px 14px;
      background: #141822;
      border-bottom: 1px solid var(--card-border);
      font-family: var(--font-mono);
      font-size: 12px;
    }
    pre {
      padding: 14px;
      font-family: var(--font-mono);
      font-size: 12.5px;
      line-height: 1.6;
      overflow-x: auto;
      color: #c9d1d9;
    }
    .kw { color: #ff7b72; font-weight: 600; }
    .fn { color: #d2a8ff; }
    .num { color: #79c0ff; }
    .cm { color: #8b949e; font-style: italic; }
  </style>
</head>
<body>
  <div class="container">
    <header>
      <div>
        <h1>Differential Performance &amp; Ergonomics Suite</h1>
        <p style="color: var(--muted); font-size: 14px; margin-top: 4px;">Симметричный стенд Nim 2.2.12 (--mm:orc -march=native -O3 -flto) vs Rust 1.96.0 (LTO=fat, native) • Warmup=2, Runs=11</p>
      </div>
      <div class="badge">AMD Ryzen 3 3200U (2C/4T) • MinGW GCC 11.1 vs Rust MSVC • Idle Machine</div>
    </header>

    <div class="kpi-grid">
      <div class="kpi-card">
        <div class="kpi-title">UltraSort 10M int64 (Nim --mm:orc)</div>
        <div class="kpi-value kpi-val-nim">61.17 ms</div>
        <div class="kpi-diff">med 66.61 ms vs Rust 79.72 ms (~1.20× быстрее по медиане)</div>
      </div>
      <div class="kpi-card">
        <div class="kpi-title">FastMap 16B SSE2 (3M ops)</div>
        <div class="kpi-value kpi-val-nim">184.79 ms</div>
        <div class="kpi-note">уступает std::HashMap (129.69 ms) и RustFastMap (124.48 ms)</div>
      </div>
      <div class="kpi-card">
        <div class="kpi-title">ZeroPack POD 64 MB (Reused Buf)</div>
        <div class="kpi-value kpi-val-nim">13.56 ms</div>
        <div class="kpi-diff">med 13.56 ms vs Rust 14.61 ms (паритет; fresh Vec 52.02 ms из-за VirtualAlloc)</div>
      </div>
      <div class="kpi-card">
        <div class="kpi-title">Call-Site Unsafe</div>
        <div class="kpi-value" style="color: var(--success);">0</div>
        <div class="kpi-diff">Низкоуровневый код (cast/ptr/checks:off) изолирован в algx</div>
      </div>
    </div>

    <div class="panel">
      <div class="panel-header">
        <span>Методика и честные оговорки (Single-Machine Caveat)</span>
        <span style="font-size: 13px; color: var(--muted); font-family: var(--font-mono);">Windows 10/11 x64 • Warmup=2, Runs=11</span>
      </div>
      <p style="color: var(--muted); font-size: 13.5px; line-height: 1.65;">
        Все замеры выполнены на одной простаивающей машине (AMD Ryzen 3 3200U, 2 ядра / 4 потока, ~6 ГБ ОЗУ, схема питания High Performance) за 11 измеренных прогонов после 2 прогревочных; доверительные интервалы по множеству машин не строились.
        Nim собирается через <code>x86_64-w64-mingw32</code> GCC 11.1.0 (<code>-d:danger --mm:orc -march=native -O3 -flto</code>), Rust — через <code>x86_64-pc-windows-msvc</code> (LLVM 22.1.2, <code>lto=fat</code>).
        В дисциплине <strong>ZeroPack POD (64 МБ)</strong> с переиспользуемым буфером (<code>[3b]</code>) Nim и Rust показывают практический паритет (<strong>13.56 ms</strong> vs <strong>14.61 ms</strong> med), а разница на свежих аллокациях (<code>[3a]</code>: 14.01 ms vs 52.02 ms) отражает поведение аллокатора MSVC CRT (<code>VirtualAlloc</code>/<code>VirtualFree</code> + soft page faults), а не скорость языка.
        В хэш-таблице (3M операций с <code>SplitMix64</code>) оба Rust-варианта (<code>RustFastMap</code> 124.48 ms, <code>std::HashMap</code> 129.69 ms) быстрее <code>Nim FastMap</code> (184.79 ms).
      </p>
    </div>

    <div class="panel">
      <div class="panel-header">
        <span>Сравнение медианы по 4 дисциплинам (меньше — лучше, ms)</span>
        <span style="font-size: 13px; color: var(--muted); font-family: var(--font-mono);">--mm:orc • Median (11 runs)</span>
      </div>
      <div class="chart-container">
        <div class="chart-group">
          <div class="chart-group-title">1. UltraSort (10M int64, 4 потока)</div>
          <div class="chart-row">
            <div class="chart-label"><span>Nim algx/ultrasort (min 61.17 / med 66.61 / mean 68.77 / max 81.33)</span><span>66.61 ms</span></div>
            <div class="chart-bar-bg"><div class="chart-bar bar-nim" style="width: 36.0%;">66.61 ms</div></div>
          </div>
          <div class="chart-row">
            <div class="chart-label"><span>Rust ultra_sort_rust (min 76.05 / med 79.72 / mean 82.41 / max 98.89)</span><span>79.72 ms</span></div>
            <div class="chart-bar-bg"><div class="chart-bar bar-rust" style="width: 43.1%;">79.72 ms</div></div>
          </div>
        </div>

        <div class="chart-group">
          <div class="chart-group-title">2. Хэш-таблица: 3M ops (SplitMix64, 2^21 слотов)</div>
          <div class="chart-row">
            <div class="chart-label"><span>RustFastMap (min 112.94 / med 124.48 / mean 124.52 / max 138.94)</span><span>124.48 ms</span></div>
            <div class="chart-bar-bg"><div class="chart-bar bar-hashbrown" style="width: 67.4%;">124.48 ms</div></div>
          </div>
          <div class="chart-row">
            <div class="chart-label"><span>Rust std::HashMap + SplitMix64 (min 118.93 / med 129.69 / mean 136.11 / max 178.44)</span><span>129.69 ms</span></div>
            <div class="chart-bar-bg"><div class="chart-bar bar-rust" style="width: 70.2%;">129.69 ms</div></div>
          </div>
          <div class="chart-row">
            <div class="chart-label"><span>Nim algx/swissmap FastMap 16B SSE2 (min 160.90 / med 184.79 / mean 183.91 / max 209.85)</span><span>184.79 ms</span></div>
            <div class="chart-bar-bg"><div class="chart-bar bar-nim" style="width: 100.0%;">184.79 ms</div></div>
          </div>
        </div>

        <div class="chart-group">
          <div class="chart-group-title">3a. ZeroPack POD — свежий буфер (2M × 32B = 64 MB, эффект аллокатора MSVC)</div>
          <div class="chart-row">
            <div class="chart-label"><span>Nim ZeroPack fresh seq (min 12.96 / med 14.01 / mean 14.03 / max 15.66)</span><span>14.01 ms</span></div>
            <div class="chart-bar-bg"><div class="chart-bar bar-nim" style="width: 7.6%;">14.01 ms</div></div>
          </div>
          <div class="chart-row">
            <div class="chart-label"><span>Rust fresh Vec + copy_nonoverlapping (min 50.53 / med 52.02 / mean 52.16 / max 56.73)</span><span>52.02 ms</span></div>
            <div class="chart-bar-bg"><div class="chart-bar bar-rust" style="width: 28.2%;">52.02 ms</div></div>
          </div>
        </div>

        <div class="chart-group">
          <div class="chart-group-title">3b. ZeroPack POD — переиспользуемый буфер (2M × 32B = 64 MB, честный паритет)</div>
          <div class="chart-row">
            <div class="chart-label"><span>Nim ZeroPack reused buf (min 12.44 / med 13.56 / mean 13.50 / max 14.49)</span><span>13.56 ms</span></div>
            <div class="chart-bar-bg"><div class="chart-bar bar-nim" style="width: 7.3%;">13.56 ms</div></div>
          </div>
          <div class="chart-row">
            <div class="chart-label"><span>Rust reused Vec + copy_nonoverlapping (min 12.81 / med 14.61 / mean 15.78 / max 22.91)</span><span>14.61 ms</span></div>
            <div class="chart-bar-bg"><div class="chart-bar bar-rust" style="width: 7.9%;">14.61 ms</div></div>
          </div>
        </div>

        <div class="chart-group">
          <div class="chart-group-title">4. SimdScan 8-Way (25M int64, 1 поток)</div>
          <div class="chart-row">
            <div class="chart-label"><span>Nim algx/simdscan (min 34.88 / med 35.32 / mean 36.19 / max 43.91)</span><span>35.32 ms</span></div>
            <div class="chart-bar-bg"><div class="chart-bar bar-nim" style="width: 19.1%;">35.32 ms</div></div>
          </div>
          <div class="chart-row">
            <div class="chart-label"><span>Rust 8-Way unsafe (min 41.71 / med 43.71 / mean 43.94 / max 47.73)</span><span>43.71 ms</span></div>
            <div class="chart-bar-bg"><div class="chart-bar bar-rust" style="width: 23.7%;">43.71 ms</div></div>
          </div>
        </div>
      </div>
    </div>

    <div class="panel">
      <div class="panel-header">
        <span>Полная таблица замеров (ms)</span>
        <span style="font-size: 13px; color: var(--muted); font-family: var(--font-mono);">docs/BENCHMARK_SHOWCASE.md</span>
      </div>
      <div class="table-wrap">
        <table>
          <thead>
            <tr>
              <th>Дисциплина</th>
              <th>Реализация</th>
              <th class="num">Min</th>
              <th class="num">Median</th>
              <th class="num">Mean</th>
              <th class="num">Max</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <td>UltraSort (10M i64, 4T)</td>
              <td class="win">Nim 2.2.12 (algx/ultrasort)</td>
              <td class="num win">61.17</td>
              <td class="num win">66.61</td>
              <td class="num win">68.77</td>
              <td class="num win">81.33</td>
            </tr>
            <tr>
              <td>UltraSort (10M i64, 4T)</td>
              <td>Rust 1.96.0 (ultra_sort_rust)</td>
              <td class="num">76.05</td>
              <td class="num">79.72</td>
              <td class="num">82.41</td>
              <td class="num">98.89</td>
            </tr>
            <tr>
              <td>HashMap (3M ops, SplitMix64)</td>
              <td class="win-rust">Rust 1.96.0 (RustFastMap)</td>
              <td class="num win-rust">112.94</td>
              <td class="num win-rust">124.48</td>
              <td class="num win-rust">124.52</td>
              <td class="num win-rust">138.94</td>
            </tr>
            <tr>
              <td>HashMap (3M ops, SplitMix64)</td>
              <td>Rust 1.96.0 (std::HashMap)</td>
              <td class="num">118.93</td>
              <td class="num">129.69</td>
              <td class="num">136.11</td>
              <td class="num">178.44</td>
            </tr>
            <tr>
              <td>HashMap (3M ops, SplitMix64)</td>
              <td>Nim 2.2.12 (FastMap 16B SSE2)</td>
              <td class="num">160.90</td>
              <td class="num">184.79</td>
              <td class="num">183.91</td>
              <td class="num">209.85</td>
            </tr>
            <tr>
              <td>ZeroPack POD (fresh, 64MB)</td>
              <td class="win">Nim 2.2.12 (packBin fresh seq)</td>
              <td class="num win">12.96</td>
              <td class="num win">14.01</td>
              <td class="num win">14.03</td>
              <td class="num win">15.66</td>
            </tr>
            <tr>
              <td>ZeroPack POD (fresh, 64MB)</td>
              <td>Rust 1.96.0 (fresh Vec — VirtualAlloc/Free)</td>
              <td class="num">50.53</td>
              <td class="num">52.02</td>
              <td class="num">52.16</td>
              <td class="num">56.73</td>
            </tr>
            <tr>
              <td>ZeroPack POD (reused buf, 64MB)</td>
              <td class="win">Nim 2.2.12 (writeBin/readBin reused)</td>
              <td class="num win">12.44</td>
              <td class="num win">13.56</td>
              <td class="num win">13.50</td>
              <td class="num win">14.49</td>
            </tr>
            <tr>
              <td>ZeroPack POD (reused buf, 64MB)</td>
              <td>Rust 1.96.0 (reused Vec)</td>
              <td class="num">12.81</td>
              <td class="num">14.61</td>
              <td class="num">15.78</td>
              <td class="num">22.91</td>
            </tr>
            <tr>
              <td>SimdScan 8-Way (25M i64, 1T)</td>
              <td class="win">Nim 2.2.12 (algx/simdscan)</td>
              <td class="num win">34.88</td>
              <td class="num win">35.32</td>
              <td class="num win">36.19</td>
              <td class="num win">43.91</td>
            </tr>
            <tr>
              <td>SimdScan 8-Way (25M i64, 1T)</td>
              <td>Rust 1.96.0 (8-Way unsafe)</td>
              <td class="num">41.71</td>
              <td class="num">43.71</td>
              <td class="num">43.94</td>
              <td class="num">47.73</td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <div class="panel">
      <div class="panel-header">
        <span>Side-by-Side: Развертка суперскалярного 4-way подсчета гистограммы</span>
      </div>
      <div class="code-grid">
        <div class="code-box">
          <div class="code-topbar">
            <span style="color: var(--accent-nim);">Nim (ultrasort.nim) — Чистый AST шаблон</span>
            <span class="badge">1 вызов шаблона</span>
          </div>
          <pre><code><span class="cm"># Шаблон времени компиляции разворачивает 4x цикл
# поверх внутреннего ptr UncheckedArray[int64] в algx</span>

<span class="fn">unrollHist4</span>(
  sIdx, eIdx,
  st.hists[t],
  <span class="kw">int</span>((<span class="kw">cast</span>[<span class="kw">uint64</span>](dataPtr[it]) <span class="kw">shr</span> Shift1) <span class="kw">xor</span> SignFlip)
)</code></pre>
        </div>

        <div class="code-box">
          <div class="code-topbar">
            <span style="color: var(--accent-rust);">Rust (rust_ultra_showcase.rs) — Ручной unsafe</span>
            <span class="badge">Бойлерплейт указателей</span>
          </div>
          <pre><code><span class="cm">// Приходится обходить проверки компилятора:</span>
<span class="kw">let</span> data_addr = data.<span class="fn">as_mut_ptr</span>() <span class="kw">as</span> <span class="kw">usize</span>;
<span class="kw">let</span> cur_ptr = (data_addr + s * <span class="num">8</span>) <span class="kw">as</span> *<span class="kw">const</span> <span class="kw">i64</span>;

<span class="kw">unsafe</span> {
  <span class="kw">let</span> v = *cur_ptr;
  <span class="kw">let</span> b = ((v <span class="kw">as</span> <span class="kw">u64</span> >> Shift1) ^ SignFlip) <span class="kw">as</span> <span class="kw">usize</span>;
  *my_hist.<span class="fn">get_unchecked_mut</span>(b) += <span class="num">1</span>;
  <span class="cm">// ... дублируется 4 раза вручную</span>
}</code></pre>
        </div>
      </div>
    </div>
  </div>
</body>
</html>
"""


def main():
    output_path = Path(__file__).parent / "showcase.html"
    output_path.write_text(HTML_TEMPLATE, encoding="utf-8")
    print(f"[OK] Витрина успешно сгенерирована: {output_path.resolve()}")


if __name__ == "__main__":
    main()
