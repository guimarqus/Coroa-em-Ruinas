#!/usr/bin/env python3
"""Orquestrador dos testes multiplayer (rede local real).

Sobe UM servidor Godot headless e executa sessões sequenciais com bots
reais (mesmo cliente do jogo) via WebSocket.

Suíte "fase2" (regressão da prova de 2 jogadores):
  - 10 sessões curtas, 1 longa com 10 peças (+ probes sala cheia/código
    inválido), 1 desconexão/reconexão, 1 com latência artificial +150 ms.

Suíte "fase3" (Etapa C, até 4 jogadores):
  - party com 1, 2 e 3 jogadores (rotação, magos, fases distintas)
  - entrada rápida (2 jogadores)
  - duas salas simultâneas no mesmo processo (isolamento)
  - quad: 4 magos distintos, fase 3 (vento) escolhida no lobby, puzzle
    coletivo, habilidades dos 4, desconexão/reconexão de 1 dos 4
    (+ probe de 5º jogador em sala cheia durante a sessão)
  - quad_win: vitória coletiva, puzzle entre fases cooperativo, bônus
    da sala e avanço p/ a fase 2 (um cliente com +150 ms artificiais)
  - adversarial: tipos errados/flood recusados sem SCRIPT ERROR no
    servidor (P1-1/P1-2); o resumo conta SCRIPT ERRORs do server.log

Critério de divergência (P1-4): a aprovação usa a divergência entre
réplicas APÓS o assentamento confirmado por todos os bots da sala
(velocidade/angular baixas + réplicas convergidas, sustentado — ver
_wait_settled no net_bot), com tolerância de 0,5 px / 0,5°. Réplicas
são interpolação visual de snapshots a ~20 Hz: durante a queda elas
atrasam dezenas de px em relação ao servidor e entre si (clientes
recebem snapshots em instantes diferentes, um deles com +150 ms), o
que é atraso de apresentação, não dessincronização — o estado
autoritativo é um só. Esse atraso máximo em movimento é reportado
(max_replica_lag_px), nunca usado como critério. Se algum bot não
confirmar assentamento, a sessão reprova: medir "divergência" com
peça em movimento foi o que produziu 1,50–2,90 px espúrios.

Amostra CPU/memória do servidor via /proc a cada 0,5 s no Linux. Em
Windows, executa a suíte sem métricas de processo. Escreve resumo JSON
(--out) e logs por sessão (--workdir).

Uso: python3 game/tests/run_net_tests.py --godot /caminho/Godot \
       --suite fase3 --out /tmp/resumo.json --workdir /tmp/fase3-net
"""
import argparse
import json
import math
import os
import subprocess
import sys
import threading
import time

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GAME = os.path.join(REPO, "game")


class ServerSampler(threading.Thread):
    """Amostra CPU% e RSS via /proc quando disponível."""

    def __init__(self, pid):
        super().__init__(daemon=True)
        self.pid = pid
        self.samples = []
        self._stop = threading.Event()
        self._available = os.path.exists(f"/proc/{pid}/stat")
        self._clk = os.sysconf("SC_CLK_TCK") if self._available else 0

    def _read(self):
        with open(f"/proc/{self.pid}/stat") as fh:
            parts = fh.read().split()
        ticks = int(parts[13]) + int(parts[14])
        rss_kb = 0
        with open(f"/proc/{self.pid}/status") as fh:
            for line in fh:
                if line.startswith("VmRSS:"):
                    rss_kb = int(line.split()[1])
        return ticks, rss_kb / 1024.0

    def run(self):
        if not self._available:
            return
        prev_ticks, _ = self._read()
        prev_t = time.time()
        while not self._stop.wait(0.5):
            try:
                ticks, rss_mb = self._read()
            except (FileNotFoundError, ProcessLookupError):
                break
            now = time.time()
            cpu = 100.0 * (ticks - prev_ticks) / self._clk / max(now - prev_t, 1e-6)
            self.samples.append((now, cpu, rss_mb))
            prev_ticks, prev_t = ticks, now

    def stop(self):
        self._stop.set()

    def summary(self):
        if not self.samples:
            return {}
        cpus = [s[1] for s in self.samples]
        rss = [s[2] for s in self.samples]
        return {
            "samples": len(self.samples),
            "cpu_pct_avg": sum(cpus) / len(cpus),
            "cpu_pct_max": max(cpus),
            "rss_mb_avg": sum(rss) / len(rss),
            "rss_mb_max": max(rss),
            "method": "/proc/<pid>/stat+status a cada 0,5 s (CPU% de 1 núcleo)",
        }


def bot_args(godot, url, workdir, label, spec):
    code_file = os.path.join(workdir, spec.get("code_file", f"{label}-code.txt"))
    out_json = os.path.join(workdir, f"{label}-{spec['role']}.json")
    args = [godot, "--headless", "--path", GAME, "res://tests/net_bot.tscn", "--",
            f"--role={spec['role']}", f"--scenario={spec['scenario']}",
            f"--url={url}", f"--code-file={code_file}", f"--out={out_json}",
            f"--joined-file={os.path.join(workdir, label + '-' + spec['role'] + '-joined.txt')}"]
    for key in ("name", "mage", "lobby_mage", "stage", "players",
                "drops_per_player", "drops", "timeout", "latency_ms"):
        if key in spec:
            args.append(f"--{key.replace('_', '-')}={spec[key]}")
    return args, out_json


SETTLED_TOLERANCE_PX = 0.5
SETTLED_TOLERANCE_DEG = 0.5


def divergence(bots):
    """Divergência entre réplicas de clientes da MESMA sala.

    max_replica_divergence_* é a divergência assentada (critério de
    aprovação, ver docstring do módulo); max_replica_lag_px é o maior
    atraso réplica×snapshot durante o movimento (só reportado).
    settled_ok exige todos os bots assentados e divergência dentro da
    tolerância — sem assentamento confirmado, não há medição válida.
    """
    by_code = {}
    for bot in bots:
        by_code.setdefault(bot.get("code", ""), []).append(bot)
    if len(by_code) > 1:
        parts = [divergence(group) for group in by_code.values()]
        return {
            "common_pieces": min(p["common_pieces"] for p in parts),
            "max_replica_divergence_px": max(
                p["max_replica_divergence_px"] for p in parts),
            "max_replica_divergence_deg": max(
                p["max_replica_divergence_deg"] for p in parts),
            "max_replica_vs_snapshot_px": max(
                p["max_replica_vs_snapshot_px"] for p in parts),
            "max_replica_lag_px": max(
                p["max_replica_lag_px"] for p in parts),
            "all_settled": all(p["all_settled"] for p in parts),
            "settled_ok": all(p["settled_ok"] for p in parts),
            "final_divergence_px": max(
                p["final_divergence_px"] for p in parts),
            "capture_divergence_px": max(
                (p["capture_divergence_px"] or 0.0) for p in parts),
            "rooms": len(by_code),
        }
    # Mede no estado final e, se todos capturaram, também no
    # assentamento com mais peças (ex.: torre da vitória do quad_win,
    # que some ao avançar de fase e deixaria só 1 peça p/ comparar).
    captures = [([b.get("replicas", {}) for b in bots],
                 [b.get("snapshot_pieces", {}) for b in bots])]
    if bots and all(b.get("settled_capture", {}).get("pieces", 0) > 0
                    for b in bots):
        captures.append(
            ([b["settled_capture"].get("replicas", {}) for b in bots],
             [b["settled_capture"].get("snapshot_pieces", {})
              for b in bots]))
    measured = []
    for replicas, snapshots in captures:
        common = None
        for rep in replicas:
            ids = set(rep)
            common = ids if common is None else (common & ids)
        common = common or set()
        max_pos = 0.0
        max_rot = 0.0
        max_vs_snap = 0.0
        for pid in common:
            positions = [rep[pid] for rep in replicas]
            for i in range(len(positions)):
                for j in range(i + 1, len(positions)):
                    a, b = positions[i], positions[j]
                    max_pos = max(max_pos,
                                  math.hypot(a[0] - b[0], a[1] - b[1]))
                    max_rot = max(max_rot, abs(a[2] - b[2]))
        for rep, snap_pieces in zip(replicas, snapshots):
            for pid, pos in rep.items():
                snap = snap_pieces.get(pid)
                if snap:
                    max_vs_snap = max(
                        max_vs_snap,
                        math.hypot(pos[0] - snap[0], pos[1] - snap[1]))
        measured.append({"common": len(common), "px": max_pos,
                         "deg": max_rot, "vs_snap": max_vs_snap})
    # Critério: a captura assentada sincronizada quando ela cobre
    # tantas peças quanto o estado final (o final pode misturar
    # instantes de término — ex.: peça solo do reconectado no quad,
    # torre que some no quad_win). O valor final é reportado à parte.
    chosen = measured[-1] if len(measured) > 1 \
        and measured[-1]["common"] >= measured[0]["common"] \
        else measured[0]
    max_pos, max_rot = chosen["px"], chosen["deg"]
    max_vs_snap, common_count = chosen["vs_snap"], chosen["common"]
    all_settled = bool(bots) and all(b.get("settled") for b in bots)
    settled_ok = all_settled and max_pos <= SETTLED_TOLERANCE_PX \
        and max_rot <= SETTLED_TOLERANCE_DEG \
        and (common_count > 0 or len(bots) < 2)
    return {"common_pieces": common_count,
            "max_replica_divergence_px": max_pos,
            "max_replica_divergence_deg": max_rot,
            "max_replica_vs_snapshot_px": max_vs_snap,
            "max_replica_lag_px": max(
                (b.get("max_replica_lag_px", 0.0) for b in bots),
                default=0.0),
            "all_settled": all_settled,
            "settled_ok": settled_ok,
            "final_divergence_px": measured[0]["px"],
            "capture_divergence_px": measured[-1]["px"]
            if len(measured) > 1 else None}


def run_probe(godot, url, workdir, label, action, code, name="Probe"):
    out_json = os.path.join(workdir, f"{label}-probe-{action}-{code or 'x'}.json")
    log_path = out_json.replace(".json", ".log")
    with open(log_path, "w") as log:
        proc = subprocess.run(
            [godot, "--headless", "--path", GAME, "res://tests/net_bot.tscn",
             "--", "--role=probe", "--scenario=probe", f"--url={url}",
             f"--probe-action={action}", f"--code={code}",
             f"--name={name}", f"--out={out_json}"],
            stdout=log, stderr=subprocess.STDOUT, timeout=60)
    data = json.load(open(out_json)) if os.path.exists(out_json) else {}
    return {"action": action, "code": code, "exit": proc.returncode,
            "success": data.get("success", False),
            "checks": data.get("checks", [])}


def run_session(godot, url, workdir, label, specs, probes=None,
                stagger_code_file=False):
    """specs: lista de bots. probes: lista de (action, code_or_None);
    code None = código da sala (lido do code-file)."""
    if ONLY and label not in ONLY:
        return None
    for name in os.listdir(workdir):
        if name.startswith(label + "-") and name.endswith(("-code.txt", "-joined.txt")):
            os.remove(os.path.join(workdir, name))
    started = time.time()
    procs = []
    for idx, spec in enumerate(specs):
        if idx > 0:
            # Entrada sequencial determinística: slot = ordem dos specs.
            prev = specs[idx - 1]
            joined = os.path.join(
                workdir, f"{label}-{prev['role']}-joined.txt")
            deadline = time.time() + 30
            while time.time() < deadline and not os.path.exists(joined):
                time.sleep(0.15)
        args, out_json = bot_args(godot, url, workdir, label, spec)
        log_path = out_json.replace(".json", ".log")
        log = open(log_path, "w")
        proc = subprocess.Popen(args, stdout=log, stderr=subprocess.STDOUT)
        procs.append((spec, proc, out_json, log))
    probe_results = []
    if probes:
        joined_files = [os.path.join(workdir, f"{label}-{s['role']}-joined.txt")
                        for s in specs]
        deadline = time.time() + 60
        while time.time() < deadline and not all(
                os.path.exists(f) for f in joined_files):
            time.sleep(0.2)
        time.sleep(2.0)  # partida em andamento / sala cheia de fato
        code_file = os.path.join(
            workdir, specs[0].get("code_file", f"{label}-code.txt"))
        code = open(code_file).read().strip() if os.path.exists(code_file) else ""
        for action, probe_code in probes:
            probe_results.append(run_probe(
                godot, url, workdir, label, action,
                code if probe_code is None else probe_code))
    bots = []
    exits = []
    for spec, proc, out_json, log in procs:
        try:
            exits.append(proc.wait(timeout=420))
        except subprocess.TimeoutExpired:
            proc.kill()
            exits.append(-99)
        log.close()
        bots.append(json.load(open(out_json)) if os.path.exists(out_json) else {})
    result = {
        "label": label,
        "scenario": specs[0]["scenario"],
        "players": len(specs),
        "duration_sec": time.time() - started,
        "exits": exits,
        "success": all(b.get("success") for b in bots)
                   and all(p.get("success") for p in probe_results)
                   and divergence(bots)["settled_ok"],
        "bots": bots,
        "divergence": divergence(bots),
        "probes": probe_results,
    }
    div = result["divergence"]
    print(f"[{label}] cenário={result['scenario']} jogadores={len(specs)} "
          f"sucesso={result['success']} duração={result['duration_sec']:.1f}s "
          f"div_assentada={div['max_replica_divergence_px']:.3f}px/"
          f"{div['max_replica_divergence_deg']:.3f}° "
          f"assentado={div['all_settled']} "
          f"lag_movimento={div['max_replica_lag_px']:.1f}px "
          f"peças={div['common_pieces']}", flush=True)
    if not div["settled_ok"]:
        print(f"  FAIL [divergência] assentado={div['all_settled']} "
              f"div={div['max_replica_divergence_px']:.3f}px "
              f"(tolerância {SETTLED_TOLERANCE_PX}px) "
              f"peças_comuns={div['common_pieces']}", flush=True)
    for bot in bots:
        for check in bot.get("checks", []):
            if not check.get("ok"):
                print(f"  FAIL [{bot.get('role')}] {check.get('name')} "
                      f"{check.get('detail', '')}", flush=True)
    time.sleep(1.2)  # salas encerram quando todos saem
    return result


def pair(scenario, **extra):
    host = {"role": "host", "scenario": scenario, "name": "Host",
            "mage": "gelo", "players": 2}
    guest = {"role": "guest", "scenario": scenario, "name": "Guest",
             "mage": "gelo", "players": 2}
    host.update(extra.get("host", {}))
    guest.update(extra.get("guest", {}))
    return [host, guest]


def quad(scenario, **extra):
    specs = [
        {"role": "p1", "scenario": scenario, "name": "Ana", "mage": "fogo"},
        {"role": "p2", "scenario": scenario, "name": "Beto", "mage": "gelo"},
        {"role": "p3", "scenario": scenario, "name": "Cris", "mage": "natureza"},
        {"role": "p4", "scenario": scenario, "name": "Duda", "mage": "arcano"},
    ]
    for spec in specs:
        spec["players"] = 4
        spec["timeout"] = 300
        spec.update(extra.get(spec["role"], {}))
    return specs


def fase2_sessions(godot, url, workdir, short_sessions):
    sessions = []
    for i in range(1, short_sessions + 1):
        sessions.append(run_session(godot, url, workdir,
                                    f"curta-{i:02d}", pair("short")))
    sessions.append(run_session(
        godot, url, workdir, "longa-10-pecas",
        pair("match", host={"drops": 10}, guest={"drops": 10}),
        # Sala de 2 não está mais cheia (cabe 4): probe só de código
        # inválido aqui; sala cheia é provada na suíte fase3 (quad).
        probes=[("join", "ZZZZZ")]))
    sessions.append(run_session(godot, url, workdir, "desconexao",
                                pair("disconnect")))
    sessions.append(run_session(
        godot, url, workdir, "latencia-150ms",
        pair("short", guest={"latency_ms": 150})))
    return sessions


ONLY = set()


def fase3_sessions(godot, url, workdir):
    sessions = []
    # 1 jogador sozinho na sala (começa, solta, habilidade sozinho).
    sessions.append(run_session(godot, url, workdir, "party-1-jogador", [
        {"role": "host", "scenario": "party", "name": "Solo",
         "mage": "gelo", "players": 1, "drops_per_player": 3, "stage": 0},
    ]))
    # 2 jogadores, fase 2 (cogumelo), magos distintos.
    sessions.append(run_session(godot, url, workdir, "party-2-jogadores", [
        {"role": "host", "scenario": "party", "name": "Ana",
         "mage": "fogo", "players": 2, "drops_per_player": 3, "stage": 1},
        {"role": "guest", "scenario": "party", "name": "Beto",
         "mage": "gelo", "players": 2, "drops_per_player": 3, "stage": 1},
    ]))
    # 3 jogadores, fase 3 (vento), rotação entre 3.
    sessions.append(run_session(godot, url, workdir, "party-3-jogadores", [
        {"role": "host", "scenario": "party", "name": "Ana",
         "mage": "fogo", "players": 3, "drops_per_player": 2, "stage": 2},
        {"role": "guest", "scenario": "party", "name": "Beto",
         "mage": "gelo", "players": 3, "drops_per_player": 2, "stage": 2},
        {"role": "p3", "scenario": "party", "name": "Cris",
         "mage": "natureza", "players": 3, "drops_per_player": 2, "stage": 2},
    ]))
    # Entrada rápida: primeiro cria via quick, segundo entra na mesma sala.
    sessions.append(run_session(godot, url, workdir, "entrada-rapida", [
        {"role": "host", "scenario": "quick", "name": "Ana",
         "mage": "natureza", "players": 2, "drops_per_player": 2, "stage": 0},
        {"role": "guest", "scenario": "quick", "name": "Beto",
         "mage": "arcano", "players": 2, "drops_per_player": 2, "stage": 0},
    ], stagger_code_file=True))
    # Duas salas simultâneas no mesmo processo (fases diferentes).
    sessions.append(run_session(godot, url, workdir, "duas-salas", [
        {"role": "host", "scenario": "party", "name": "Ana",
         "mage": "fogo", "players": 2, "drops_per_player": 2, "stage": 0,
         "code_file": "duas-salas-a-code.txt"},
        {"role": "guest", "scenario": "party", "name": "Beto",
         "mage": "gelo", "players": 2, "drops_per_player": 2, "stage": 0,
         "code_file": "duas-salas-a-code.txt"},
        {"role": "p1", "scenario": "party", "name": "Cris",
         "mage": "natureza", "players": 2, "drops_per_player": 2, "stage": 2,
         "code_file": "duas-salas-b-code.txt"},
        {"role": "p3", "scenario": "party", "name": "Duda",
         "mage": "arcano", "players": 2, "drops_per_player": 2, "stage": 2,
         "code_file": "duas-salas-b-code.txt"},
    ]))
    # Quad completo: lobby/magos/fase 3/puzzle/habilidades/desconexão.
    sessions.append(run_session(
        godot, url, workdir, "quad-4-jogadores",
        quad("quad", p4={"mage": "gelo", "lobby_mage": "arcano"}),
        probes=[("join", None), ("join", "ZZZZZ")]))
    # Quad vitória + puzzle entre fases + próxima fase (+150 ms no p3).
    sessions.append(run_session(
        godot, url, workdir, "quad-vitoria",
        quad("quad_win", p3={"latency_ms": 150})))
    # Adversarial curto (1 jogador): malformadas + flood, depois joga.
    sessions.append(run_session(godot, url, workdir, "adversarial-tipos", [
        {"role": "host", "scenario": "adversarial", "name": "Eva",
         "mage": "gelo", "players": 1, "stage": 0},
    ]))
    return sessions


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", required=True)
    parser.add_argument("--port", type=int, default=8911)
    parser.add_argument("--out", required=True)
    parser.add_argument("--workdir", required=True)
    parser.add_argument("--suite", choices=["fase2", "fase3", "all"],
                        default="fase2")
    parser.add_argument("--short-sessions", type=int, default=10)
    parser.add_argument("--only", default="",
                        help="depuração: só as sessões com estes rótulos "
                             "(separados por vírgula); padrão = todas")
    args = parser.parse_args()
    os.makedirs(args.workdir, exist_ok=True)
    url = f"ws://127.0.0.1:{args.port}"

    server_log = open(os.path.join(args.workdir, "server.log"), "w")
    server = subprocess.Popen(
        [args.godot, "--headless", "--path", GAME, "--", "--server",
         f"--port={args.port}",
         # Roteiro quad resolve a memória de runas coletiva: força o
         # tipo no servidor (operador), mantendo a dificuldade da fase.
         "--puzzle-kind=memoria"],
        stdout=server_log, stderr=subprocess.STDOUT)
    sampler = ServerSampler(server.pid)
    sessions = []
    started = time.time()
    try:
        time.sleep(2.0)
        if server.poll() is not None:
            print("Servidor morreu ao subir; veja server.log", file=sys.stderr)
            return 1
        sampler.start()
        ONLY.update(x.strip() for x in args.only.split(",") if x.strip())
        if args.suite in ("fase2", "all"):
            sessions += fase2_sessions(args.godot, url, args.workdir,
                                       args.short_sessions)
        if args.suite in ("fase3", "all"):
            sessions += fase3_sessions(args.godot, url, args.workdir)
        sessions = [s for s in sessions if s is not None]
    finally:
        sampler.stop()
        server.terminate()
        try:
            server.wait(timeout=10)
        except subprocess.TimeoutExpired:
            server.kill()
        server_log.close()

    def agg(key_path):
        values = []
        for s in sessions:
            for bot in s["bots"]:
                node = bot
                for key in key_path:
                    node = node.get(key, {}) if isinstance(node, dict) else {}
                if isinstance(node, (int, float)):
                    values.append(node)
        if not values:
            return {}
        return {"avg": sum(values) / len(values), "min": min(values),
                "max": max(values), "count": len(values)}

    server_script_errors = 0
    try:
        with open(os.path.join(args.workdir, "server.log")) as fh:
            server_script_errors = fh.read().count("SCRIPT ERROR")
    except OSError:
        pass
    summary = {
        "suite": args.suite,
        "server_script_errors": server_script_errors,
        "total_duration_sec": time.time() - started,
        "sessions_total": len(sessions),
        "sessions_success": sum(1 for s in sessions if s["success"]),
        "server": sampler.summary(),
        "rtt_ms_all_clients": agg(["stats", "rtt_avg_ms"]),
        "snapshot_avg_bytes": agg(["stats", "snapshot_avg_bytes"]),
        "snapshot_rate_hz": agg(["stats", "snapshot_rate_hz"]),
        "bytes_in_per_sec_per_client": agg(["stats", "bytes_in_per_sec"]),
        "bytes_out_per_sec_per_client": agg(["stats", "bytes_out_per_sec"]),
        "max_settled_divergence_px": max(
            (s["divergence"]["max_replica_divergence_px"] for s in sessions),
            default=0.0),
        "max_replica_lag_px": max(
            (s["divergence"]["max_replica_lag_px"] for s in sessions),
            default=0.0),
        "all_sessions_settled": all(
            s["divergence"]["all_settled"] for s in sessions),
        "sessions": sessions,
    }
    with open(args.out, "w") as fh:
        json.dump(summary, fh, indent=1, ensure_ascii=False)
    print(json.dumps({k: v for k, v in summary.items() if k != "sessions"},
                     indent=1, ensure_ascii=False))
    ok = summary["sessions_success"] == summary["sessions_total"] \
        and server_script_errors == 0
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
