#!/usr/bin/env python3
"""Orquestrador dos testes multiplayer da Fase 2 (rede local real).

Sobe UM servidor Godot headless e executa sessões sequenciais com 2 bots
reais (mesmo cliente do jogo) via WebSocket:
  - 10 sessões curtas (criar/entrar por código, inválidas/trapaça, turnos,
    congelar do parceiro, reinício)
  - 1 sessão longa com 10 peças soltadas alternando turno (+ probes de
    sala cheia/servidor ocupado durante a sessão)
  - 1 sessão de desconexão/reconexão ao mesmo slot
  - 1 sessão curta com latência artificial de +150 ms no convidado
Amostra CPU/memória do processo servidor via /proc a cada 0,5 s.
Escreve um resumo JSON (--out) e logs por sessão (--workdir).

Uso: python3 game/tests/run_net_tests.py --godot /caminho/Godot \
       --out /tmp/resumo-fase2.json --workdir /tmp/fase2-net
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
    """Amostra CPU% (delta de utime+stime) e RSS do servidor via /proc."""

    def __init__(self, pid):
        super().__init__(daemon=True)
        self.pid = pid
        self.samples = []  # (t, cpu_pct, rss_mb)
        self._stop = threading.Event()
        self._clk = os.sysconf("SC_CLK_TCK")

    def _read(self):
        with open(f"/proc/{self.pid}/stat") as fh:
            parts = fh.read().split()
        ticks = int(parts[13]) + int(parts[14])
        with open(f"/proc/{self.pid}/status") as fh:
            rss_kb = 0
            for line in fh:
                if line.startswith("VmRSS:"):
                    rss_kb = int(line.split()[1])
        return ticks, rss_kb / 1024.0

    def run(self):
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


def run_bot(godot, role, scenario, url, workdir, label, extra=None, timeout=150):
    code_file = os.path.join(workdir, f"{label}-code.txt")
    out_json = os.path.join(workdir, f"{label}-{role}.json")
    log_path = os.path.join(workdir, f"{label}-{role}.log")
    args = [godot, "--headless", "--path", GAME, "res://tests/net_bot.tscn", "--",
            f"--role={role}", f"--scenario={scenario}", f"--url={url}",
            f"--code-file={code_file}", f"--out={out_json}"]
    if role == "guest":
        args.append(f"--joined-file={os.path.join(workdir, label + '-joined.txt')}")
    if extra:
        args += extra
    log = open(log_path, "w")
    proc = subprocess.Popen(args, stdout=log, stderr=subprocess.STDOUT)
    return proc, out_json, log_path


def divergence(host, guest):
    """Divergência máxima entre réplicas dos dois clientes e vs snapshot."""
    max_pos = 0.0
    max_rot = 0.0
    common = set(host.get("replicas", {})) & set(guest.get("replicas", {}))
    for pid in common:
        a, b = host["replicas"][pid], guest["replicas"][pid]
        max_pos = max(max_pos, math.hypot(a[0] - b[0], a[1] - b[1]))
        max_rot = max(max_rot, abs(a[2] - b[2]))
    max_vs_snap = 0.0
    for bot in (host, guest):
        for pid, pos in bot.get("replicas", {}).items():
            snap = bot.get("snapshot_pieces", {}).get(pid)
            if snap:
                max_vs_snap = max(max_vs_snap,
                                  math.hypot(pos[0] - snap[0], pos[1] - snap[1]))
    return {"common_pieces": len(common), "max_replica_divergence_px": max_pos,
            "max_replica_divergence_deg": max_rot,
            "max_replica_vs_snapshot_px": max_vs_snap}


def run_session(godot, url, workdir, label, scenario, guest_extra=None,
                host_extra=None, probes=False):
    for suffix in ("-code.txt", "-joined.txt"):
        path = os.path.join(workdir, label + suffix)
        if os.path.exists(path):
            os.remove(path)
    started = time.time()
    host_proc, host_json, _ = run_bot(godot, "host", scenario, url, workdir,
                                      label, host_extra)
    guest_proc, guest_json, _ = run_bot(godot, "guest", scenario, url, workdir,
                                        label, guest_extra)
    probe_results = []
    if probes:
        joined = os.path.join(workdir, label + "-joined.txt")
        code_file = os.path.join(workdir, label + "-code.txt")
        deadline = time.time() + 30
        while time.time() < deadline and not (os.path.exists(joined)
                                              and os.path.exists(code_file)):
            time.sleep(0.2)
        code = open(code_file).read().strip() if os.path.exists(code_file) else ""
        for action, probe_code in (("join", code), ("create", ""), ("join", "ZZZZZ")):
            out_json = os.path.join(workdir, f"{label}-probe-{action}-{probe_code or 'x'}.json")
            log_path = out_json.replace(".json", ".log")
            with open(log_path, "w") as log:
                proc = subprocess.run(
                    [godot, "--headless", "--path", GAME, "res://tests/net_bot.tscn",
                     "--", "--role=probe", "--scenario=probe", f"--url={url}",
                     f"--probe-action={action}", f"--code={probe_code}",
                     f"--out={out_json}"],
                    stdout=log, stderr=subprocess.STDOUT, timeout=60)
            data = json.load(open(out_json)) if os.path.exists(out_json) else {}
            probe_results.append({"action": action, "code": probe_code,
                                  "exit": proc.returncode,
                                  "success": data.get("success", False),
                                  "checks": data.get("checks", [])})
    host_exit = host_proc.wait(timeout=180)
    guest_exit = guest_proc.wait(timeout=180)
    host = json.load(open(host_json)) if os.path.exists(host_json) else {}
    guest = json.load(open(guest_json)) if os.path.exists(guest_json) else {}
    result = {
        "label": label, "scenario": scenario,
        "duration_sec": time.time() - started,
        "host_exit": host_exit, "guest_exit": guest_exit,
        "success": bool(host.get("success")) and bool(guest.get("success")),
        "host": host, "guest": guest,
        "divergence": divergence(host, guest),
        "probes": probe_results,
    }
    print(f"[{label}] cenário={scenario} sucesso={result['success']} "
          f"duração={result['duration_sec']:.1f}s "
          f"divergência={result['divergence']['max_replica_divergence_px']:.3f}px "
          f"peças={result['divergence']['common_pieces']}", flush=True)
    time.sleep(1.0)  # sala reseta quando os dois saem
    return result


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", required=True)
    parser.add_argument("--port", type=int, default=8911)
    parser.add_argument("--out", required=True)
    parser.add_argument("--workdir", required=True)
    parser.add_argument("--short-sessions", type=int, default=10)
    args = parser.parse_args()
    os.makedirs(args.workdir, exist_ok=True)
    url = f"ws://127.0.0.1:{args.port}"

    server_log = open(os.path.join(args.workdir, "server.log"), "w")
    server = subprocess.Popen(
        [args.godot, "--headless", "--path", GAME, "--", "--server",
         f"--port={args.port}"],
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
        for i in range(1, args.short_sessions + 1):
            sessions.append(run_session(args.godot, url, args.workdir,
                                        f"curta-{i:02d}", "short"))
        sessions.append(run_session(args.godot, url, args.workdir,
                                    "longa-10-pecas", "match",
                                    host_extra=["--drops=10"],
                                    guest_extra=["--drops=10"], probes=True))
        sessions.append(run_session(args.godot, url, args.workdir,
                                    "desconexao", "disconnect"))
        sessions.append(run_session(args.godot, url, args.workdir,
                                    "latencia-150ms", "short",
                                    guest_extra=["--latency-ms=150"]))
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
            for role in ("host", "guest"):
                node = s[role]
                for key in key_path:
                    node = node.get(key, {}) if isinstance(node, dict) else {}
                if isinstance(node, (int, float)):
                    values.append(node)
        if not values:
            return {}
        return {"avg": sum(values) / len(values), "min": min(values),
                "max": max(values), "count": len(values)}

    summary = {
        "total_duration_sec": time.time() - started,
        "sessions_total": len(sessions),
        "sessions_success": sum(1 for s in sessions if s["success"]),
        "server": sampler.summary(),
        "rtt_ms_all_clients": agg(["stats", "rtt_avg_ms"]),
        "snapshot_avg_bytes": agg(["stats", "snapshot_avg_bytes"]),
        "snapshot_rate_hz": agg(["stats", "snapshot_rate_hz"]),
        "bytes_in_per_sec_per_client": agg(["stats", "bytes_in_per_sec"]),
        "bytes_out_per_sec_per_client": agg(["stats", "bytes_out_per_sec"]),
        "max_divergence_px": max(
            (s["divergence"]["max_replica_divergence_px"] for s in sessions),
            default=0.0),
        "sessions": sessions,
    }
    with open(args.out, "w") as fh:
        json.dump(summary, fh, indent=1, ensure_ascii=False)
    print(json.dumps({k: v for k, v in summary.items() if k != "sessions"},
                     indent=1, ensure_ascii=False))
    return 0 if summary["sessions_success"] == summary["sessions_total"] else 1


if __name__ == "__main__":
    sys.exit(main())
