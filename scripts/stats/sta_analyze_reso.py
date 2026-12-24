#!/usr/bin/env python3
# ===========================================================================
# sta_analyze_reso.py — статический анализ задержек rdrop_reso
# для XC6SLX9-2 (-2).
#
# Вход: плоский JSON-нетлист, полученный Yosys synth_xilinx -family xc6s.
# Модель задержек: DS162 (Table 39), speed grade -2, максимальные задержки
# ячеек; routing/place-and-route не учитываются.
#
# Использование:
#   python3 scripts/stats/sta_analyze_reso.py [путь_к_json]
# ===========================================================================

import json
import sys
from collections import defaultdict, deque
from pathlib import Path

DEFAULT_JSON = "build/stats/rdrop_reso_xc6s/rdrop_reso_xc6s.json"

# Задержки ячеек, ns (XC6SLX9-2, DS162 Table 39, max)
T_LUT = 0.380
T_INV = 0.380
T_MUXF7 = 0.230
T_MUXF8 = 0.040

# CARRY4: 4 бита = A..D (снизу вверх).
# TOPCY A/B/C/D = 0.72/0.71/0.49/0.48 ns (включая LUT 0.38)
# TAXCY..TDXCY = 0.40/0.24/0.18/0.14 ns
# TBYP = 0.13 ns на 4-битное звено => 0.0325 ns на бит
# TCIN A/B/C/D = 0.29/0.46/0.41/0.44 ns
CARRY_PROP = 0.0325
TOPCY = [0.72, 0.71, 0.49, 0.48]
TAXCY = [0.40, 0.24, 0.18, 0.14]
TCIN = [0.29, 0.46, 0.41, 0.44]
S_TO_CO = [TOPCY[i] - T_LUT - (3 - i) * CARRY_PROP for i in range(4)]
DI_TO_CO = [TAXCY[i] - (3 - i) * CARRY_PROP for i in range(4)]
S_TO_O = [0.15] * 4

# Тайминги регистров XC6SLX9-2 (-2): TCKO и setup-времена по входам.
FF_TYPES = ("FDCE", "FDRE")
FF_TCKO = 0.64
FF_SETUP = (
    ("D", 0.74),
    ("CE", 0.59),
    ("R", 0.49),
    ("CLR", 0.49),
)


def load_design(path: Path):
    data = json.loads(path.read_text(encoding="utf-8"))
    return data["modules"]["rdrop_reso"]


def build_bit_names(module):
    bitnames = {}
    for name, info in module.get("netnames", {}).items():
        bits = info["bits"]
        for idx, bit in enumerate(bits):
            if not isinstance(bit, int):
                continue
            label = name if len(bits) == 1 else f"{name}[{idx}]"
            score = (name.startswith("$"), len(label), label)
            cur = bitnames.get(bit)
            if cur is None or score < cur[0]:
                bitnames[bit] = (score, label)

    def bit_name(bit):
        if not isinstance(bit, int):
            return str(bit)
        return bitnames[bit][1] if bit in bitnames else f"bit{bit}"

    return bit_name


def build_graph(module, bit_name):
    cells = module["cells"]
    ports = module["ports"]

    sources = {}
    for pname, pinfo in ports.items():
        if pinfo["direction"] == "input":
            for bit in pinfo["bits"]:
                if isinstance(bit, int):
                    sources.setdefault(bit, (0.0, f"input {pname}", "input"))

    endpoints = defaultdict(list)
    for cname, cell in cells.items():
        if cell["type"] not in FF_TYPES:
            continue
        con = cell["connections"]
        q = con["Q"][0]
        sources[q] = (FF_TCKO, f"{cell['type']} {cname} TCKO", "ff")
        for pin, setup in FF_SETUP:
            for bit in con.get(pin, []):
                if isinstance(bit, int):
                    endpoints[bit].append((setup, pin, cname))

    edges = defaultdict(list)

    def add_edge(src, dst, delay, cell_type, from_pin, to_pin):
        if isinstance(src, int) and isinstance(dst, int):
            edges[src].append((dst, delay, cell_type, from_pin, to_pin))

    for cname, cell in cells.items():
        cell_type = cell["type"]
        con = cell["connections"]

        if cell_type.startswith("LUT"):
            for pin, bits in con.items():
                if not pin.startswith("I"):
                    continue
                for bit in bits:
                    for out_bit in con["O"]:
                        add_edge(bit, out_bit, T_LUT, cell_type, pin, "O")

        elif cell_type == "INV":
            for bit in con["I"]:
                for out_bit in con["O"]:
                    add_edge(bit, out_bit, T_INV, cell_type, "I", "O")

        elif cell_type in ("MUXF7", "MUXF8"):
            delay = T_MUXF7 if cell_type == "MUXF7" else T_MUXF8
            for pin in ("I0", "I1", "S"):
                for bit in con.get(pin, []):
                    for out_bit in con["O"]:
                        add_edge(bit, out_bit, delay, cell_type, pin, "O")

        elif cell_type == "BUFG":
            for bit in con["I"]:
                for out_bit in con["O"]:
                    add_edge(bit, out_bit, 0.0, cell_type, "I", "O")

        elif cell_type == "CARRY4":
            ci = con.get("CI", [None])[0]
            cyinit = con.get("CYINIT", [None])[0]
            s_bits = con.get("S", [])
            di_bits = con.get("DI", [])
            co_bits = con.get("CO", [])
            o_bits = con.get("O", [])

            for i in range(4):
                if i < len(co_bits) and isinstance(co_bits[i], int):
                    dst = co_bits[i]
                    for src in (ci, cyinit):
                        if isinstance(src, int):
                            add_edge(src, dst, (i + 1) * CARRY_PROP,
                                     cell_type, "CI/CYINIT", f"CO[{i}]")
                    for j in range(i + 1):
                        if j < len(s_bits) and isinstance(s_bits[j], int):
                            add_edge(s_bits[j], dst,
                                     S_TO_CO[j] + (i - j) * CARRY_PROP,
                                     cell_type, f"S[{j}]", f"CO[{i}]")
                        if j < len(di_bits) and isinstance(di_bits[j], int):
                            add_edge(di_bits[j], dst,
                                     DI_TO_CO[j] + (i - j) * CARRY_PROP,
                                     cell_type, f"DI[{j}]", f"CO[{i}]")

                if i < len(o_bits) and isinstance(o_bits[i], int):
                    dst = o_bits[i]
                    if i < len(s_bits) and isinstance(s_bits[i], int):
                        add_edge(s_bits[i], dst, S_TO_O[i],
                                 cell_type, f"S[{i}]", f"O[{i}]")
                    for src in (ci, cyinit):
                        if isinstance(src, int):
                            add_edge(src, dst, TCIN[i],
                                     cell_type, "CI/CYINIT", f"O[{i}]")
                    for j in range(i):
                        if j < len(s_bits) and isinstance(s_bits[j], int):
                            add_edge(s_bits[j], dst,
                                     S_TO_CO[j] + (i - j) * CARRY_PROP + S_TO_O[i],
                                     cell_type, f"S[{j}]", f"O[{i}]")
                        if j < len(di_bits) and isinstance(di_bits[j], int):
                            add_edge(di_bits[j], dst,
                                     DI_TO_CO[j] + (i - j) * CARRY_PROP + S_TO_O[i],
                                     cell_type, f"DI[{j}]", f"O[{i}]")

    return sources, endpoints, edges


def longest_paths(sources, edges):
    dist = {bit: delay for bit, (delay, _desc, _kind) in sources.items()}
    prev = {}
    queue = deque(dist.keys())
    in_queue = set(dist.keys())

    # Релаксация в стиле SPFA для поиска максимального пути в DAG.
    limit = 200000
    count = 0
    while queue and count < limit:
        u = queue.popleft()
        in_queue.discard(u)
        count += 1
        du = dist[u]
        for v, delay, cell_type, from_pin, to_pin in edges.get(u, []):
            nd = du + delay
            if nd > dist.get(v, -1e9) + 1e-12:
                dist[v] = nd
                prev[v] = (u, delay, cell_type, from_pin, to_pin)
                if v not in in_queue:
                    queue.append(v)
                    in_queue.add(v)
    return dist, prev


def reconstruct(bit, prev):
    path = []
    while prev.get(bit) is not None:
        u, delay, cell_type, from_pin, to_pin = prev[bit]
        path.append((u, bit, delay, cell_type, from_pin, to_pin))
        bit = u
    path.reverse()
    return path, bit


def collect_scores(dist, prev, endpoints, bit_name):
    result = []
    for bit, eps in endpoints.items():
        if bit not in dist:
            continue
        for setup, pin, cname in eps:
            path, start = reconstruct(bit, prev)
            result.append((dist[bit] + setup, bit, pin, cname, setup, start, path))
    result.sort(reverse=True, key=lambda item: item[0])
    return result


def cell_type_of(module, cname):
    return module["cells"][cname]["type"]


def print_path(path, start, bit_name, sources, include_net=False):
    print(f"    start: {bit_name(start)} ({sources[start][1] if start in sources else '?'})")
    for u, v, delay, cell_type, from_pin, to_pin in path:
        if include_net:
            print(f"    +{delay:.3f} ns  {cell_type:6s} {from_pin}->{to_pin} "
                  f"{bit_name(u)} -> {bit_name(v)}")
        else:
            print(f"    +{delay:.3f} ns  {cell_type:6s} {from_pin}->{to_pin}")


def main():
    json_path = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(DEFAULT_JSON)
    if not json_path.is_file():
        print(f"[sta_analyze] ОШИБКА: файл не найден: {json_path}")
        sys.exit(1)

    module = load_design(json_path)
    bit_name = build_bit_names(module)
    sources, endpoints, edges = build_graph(module, bit_name)

    ff_sources = {b: v for b, v in sources.items() if v[2] == "ff"}
    in_sources = {b: v for b, v in sources.items() if v[2] == "input"}
    ff_dist, ff_prev = longest_paths(ff_sources, edges)
    in_dist, in_prev = longest_paths(in_sources, edges)

    res_ff = collect_scores(ff_dist, ff_prev, endpoints, bit_name)
    res_in = collect_scores(in_dist, in_prev, endpoints, bit_name)

    print("=== XC6SLX9-2 DS162 -2 cell-delay model (no routing) ===")
    if res_ff:
        print(f"Max reg->reg period (Tco+logic+Tsetup): {res_ff[0][0]:.3f} ns "
              f"-> Fmax <= {1000.0 / res_ff[0][0]:.1f} MHz")
    else:
        print("Reg->reg paths: none (single pipeline stage, FFs are outputs)")
    if res_in:
        print(f"Max input->reg arrival (input=0 + logic + setup): {res_in[0][0]:.3f} ns")

    if res_ff:
        # Уникальные стартовые цепи (разные start net)
        print("\nTop reg->reg paths (unique start nets):")
        seen = set()
        shown = 0
        for total, bit, pin, cname, setup, start, path in res_ff:
            key = bit_name(start)
            if key in seen:
                continue
            seen.add(key)
            shown += 1
            print(f"  {total:.3f} ns  {bit_name(start)} -> {cname}.{pin} "
                  f"({len(path)} comb cells)")
            if shown >= 6:
                break

        print("\nCritical path breakdown:")
        total, bit, pin, cname, setup, start, path = res_ff[0]
        ff_type = cell_type_of(module, cname)
        print(f"  endpoint: {cname}.{pin}, setup {setup:.3f} ns, total {total:.3f} ns")
        print_path(path, start, bit_name, sources)
        print(f"    +{setup:.3f} ns  {ff_type} {pin} setup")

        # Второй путь с другим конечным битом
        for total2, bit2, pin2, cname2, setup2, start2, path2 in res_ff:
            if bit2 == bit:
                continue
            print("\nSecond reg->reg path:")
            ff_type2 = cell_type_of(module, cname2)
            print(f"  endpoint: {cname2}.{pin2}, total {total2:.3f} ns")
            print_path(path2, start2, bit_name, sources)
            print(f"    +{setup2:.3f} ns  {ff_type2} {pin2} setup")
            break

    if res_in:
        print("\nCritical input->reg path breakdown:")
        total, bit, pin, cname, setup, start, path = res_in[0]
        ff_type = cell_type_of(module, cname)
        print(f"  endpoint: {cname}.{pin}, setup {setup:.3f} ns, total {total:.3f} ns")
        print_path(path, start, bit_name, sources)
        print(f"    +{setup:.3f} ns  {ff_type} {pin} setup")

    # Пути reg -> output
    out_bits = {}
    for pname, pinfo in module["ports"].items():
        if pinfo["direction"] == "output":
            for bit in pinfo["bits"]:
                if isinstance(bit, int):
                    out_bits[bit] = pname
    out_res = []
    for bit, pname in out_bits.items():
        if bit in ff_dist:
            path, start = reconstruct(bit, ff_prev)
            out_res.append((ff_dist[bit], pname, start, path))
    out_res.sort(reverse=True, key=lambda item: item[0])
    if out_res:
        print("\nTop reg->output paths:")
        for total, pname, start, path in out_res[:3]:
            print(f"  {total:.3f} ns  {bit_name(start)} -> output {pname}")


if __name__ == "__main__":
    main()
