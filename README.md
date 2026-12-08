# AQM Bufferbloat Analysis - ns-3 Simulation

**BE CSE Mini Project** — Performance analysis of AQM algorithms for mitigating bufferbloat in TCP/UDP networks.

## Overview

This project compares 4 Active Queue Management (AQM) algorithms on a dumbbell topology using ns-3's **FlentApplication** (from MR !2968, branch `GSoC-2026-flent-application`):

| Queue Disc | Type | Description |
|------------|------|-------------|
| **PfifoFast** | Baseline | Linux default 3-band FIFO (no AQM) |
| **FqCoDel** | Flow Queue + CoDel | Per-flow CoDel + DRR scheduling |
| **FqPie** | Flow Queue + PIE | Per-flow PIE latency controller + DRR |
| **FqCobalt** | Flow Queue + Cobalt | Combined CoDel + BLUE for RTT fairness |

## Supported Flent Tests

Based on the FlentApplication source (commit from `GSoC-2026-flent-application` branch):

| Test | Traffic Pattern (per client) | Use Case |
|------|------------------------------|----------|
| `tcp_upload` | 1 TCP flow (client→server) | Upstream saturation |
| `tcp_download` | 1 TCP flow (server→client) | Downstream saturation |
| `rrul` | **4 TCP up + 4 TCP down + 3 UDP echo** (DSCP BE/BK/CS5/EF) | **Mixed TCP+UDP realistic load** |

> **Note**: Only `rrul` exercises UDP traffic (via `UdpEchoClient`/`UdpEchoServer` with DSCP marking). There are no pure UDP-only tests in FlentApplication.
>
> **JSON Output**: UDP echo RTT is NOT in Flent JSON (only in FlowMonitor). Analyzer uses Flent JSON only.

## Topology

```
[Client 0] ─┐
[Client 1] ─┼── 100Mbps/1ms ── [R1] ─── 10Mbps/10ms (bottleneck) ─── [R2] ── 100Mbps/1ms ── [Server 0]
[Client 2] ─┘                      │    AQM on BOTH directions          │             [Server 1]
                                   │  R1→R2: uploads + UDP              │             [Server 2]
                                   │  R2→R1: downloads                  │
                                   └────────────────────────────────────┘
```

**3 client nodes (C0-C2) on left, 3 server nodes (D0-D2) on right**, each client Ci paired with server Di.

**Bidirectional bottleneck**: RRUL sends traffic both ways, so AQM is installed on:
- **R1→R2 egress** (handles 4 TCP uploads + 3 UDP pings per client)
- **R2→R1 egress** (handles 4 TCP downloads per client)

## Flow Counts Per Run

With `--nClients=3` (default):

| Test | TCP Flows (total) | UDP Flows (total) | Description |
|------|-------------------|-------------------|-------------|
| `tcp_upload` | 3 (1 per client) | 0 | 3 upload flows |
| `tcp_download` | 3 (1 per client) | 0 | 3 download flows |
| `rrul` | **24** (8 per client × 3) | **9** (3 per client × 3) | 4 up + 4 down + 3 UDP per client |

> **JSON only contains TCP flows** (UDP echo not tracked separately in Flent JSON).
> Analyzer computes metrics from Flent JSON only.

## Files

| File | Description |
|------|-------------|
| `aqm-bufferbloat-simulation.cc` | Main ns-3 simulation (place in `scratch/`) |
| `run_all_sims.sh` | Bash script to run all 4×3×N combinations |
| `analyze_results.py` | Python script to parse JSON, compute metrics, generate plots |
| `CLAUDE.md` | Project context for Claude Code |
| `API_UNCERTAINTIES.md` | APIs to verify on compile |
| `check_apis.sh` | Verification script (run from ns-3 root) |

## Prerequisites (on Ubuntu)

```bash
# 1. Clone ns-3 with FlentApplication branch (or use master which has it)
git clone https://gitlab.com/nsnam/ns-3-dev.git
cd ns-3-dev
# FlentApplication is in master as of 2024; if not, checkout branch:
# git checkout GSoC-2026-flent-application

# 2. Install dependencies
sudo apt update
sudo apt install -y g++ python3 cmake ninja-build libxml2-dev libboost-all-dev

# 3. Copy simulation file to scratch/
cp /path/to/aqm-bufferbloat-simulation.cc scratch/

# 4. Copy runner and analyzer to ns-3-dev/
cp /path/to/run_all_sims.sh .
cp /path/to/analyze_results.py .
chmod +x run_all_sims.sh

# 5. Configure and build (CMake via ./ns3 wrapper)
./ns3 configure -d optimized
./ns3 build
```

## Running Simulations

### Single run (for testing)
```bash
./ns3 run "scratch/aqm-bufferbloat-simulation --queueDisc=FqCoDel --test=rrul --seed=1 --simTime=60 --nClients=3"
```

### Full suite (all combinations, 5 seeds each = 60 runs)
```bash
./run_all_sims.sh results 1 2 3 4 5
```

This creates:
```
results/
├── FqCoDel_rrul_s1/
│   ├── flent-FqCoDel-rrul-client0-s1.json
│   ├── flent-FqCoDel-rrul-client1-s1.json
│   └── flent-FqCoDel-rrul-client2-s1.json
├── FqCoDel_rrul_s2/
...
├── FqPie_tcp_upload_s1/
...
```

### NetAnim demo run (short visualization)
```bash
# Keep simTime short (5-10s) so the XML trace stays small and clean in NetAnim
./ns3 run "scratch/aqm-bufferbloat-simulation --queueDisc=FqCoDel --test=rrul --seed=1 --simTime=5 --outputDir=netanim_demo --netanim=true"
```
This writes `netanim_demo/netanim-FqCoDel-rrul-s1.xml` with dumbbell node coordinates (`C0..C2` left, `R1`/`R2` middle, `D0..D2` right) and packet metadata enabled.

### CLI Arguments

| Argument | Default | Description |
|----------|---------|-------------|
| `--queueDisc` | `FqCoDel` | `PfifoFast`, `FqCoDel`, `FqPie`, `FqCobalt` |
| `--test` | `rrul` | `tcp_upload`, `tcp_download`, `rrul` |
| `--nClients` | `3` | Number of client/server pairs (1-10) |
| `--seed` | `1` | RNG seed |
| `--run` | `1` | RNG run number |
| `--simTime` | `60.0` | Simulation duration (seconds) |
| `--outputDir` | `.` | Output directory for JSON/traces |
| `--pcap` | `false` | Enable PCAP tracing on bottleneck |
| `--enableBql` | `true` | Enable BQL (`DynamicQueueLimits`) on bottleneck |
| `--netanim` | `false` | Enable NetAnim XML trace output |

## Analyzing Results

```bash
# Optional: install seaborn for clean styling, time-series bands, and flow-fairness plots
pip3 install seaborn pandas matplotlib numpy

# Parse all JSON, compute metrics, generate CSV + plots
python3 analyze_results.py results aqm_results.csv plots/
```

Generated plots in `plots/` follow standard AQM/RFC 7928 evaluation figures:
- `timeseries_bufferbloat_<test>.png` — Stacked RTT and total TCP goodput over simulation time (±1 SD bands)
- `rtt_cdf_<test>.png` — Empirical CDF of Ping RTT (log scale, with median & p99 in legend)
- `tradeoff_throughput_vs_rtt.png` — Throughput vs. RTT tradeoff frontier with per-seed points and ±1 SD crosshairs
- `rrul_flow_fairness.png` — Per-flow upload/download TCP goodput spread in `rrul`
- `comparison_<test>.png` and `<metric>_all_tests.png` — Mean ± SD bars overlaid with per-seed strip points

### Output Metrics

The analysis computes per-configuration (queue_disc × test):

| Metric | Description |
|--------|-------------|
| `total_tcp_throughput_mbps` | Sum of all **TCP** flow throughputs |
| `mean_tcp_latency_ms` | Average TCP latency (ms) |
| `jfi_flow_tcp_throughput` | **Jain's Fairness Index** over all TCP flows (flow-level fairness) |
| `jfi_client_tcp_throughput` | **Jain's Fairness Index** over per-client aggregate TCP throughput (user-level fairness) |
| `total_loss` | Total packets dropped |
| `mean_loss_per_flow` | Average loss per flow |

> **UDP RTT not in Flent JSON** — use FlowMonitor output (printed to console) for UDP metrics.

**JFI Details:**
- **Flow-level JFI** (`jfi_flow_tcp_throughput`): Computed over all TCP flows in the run
  - rrul: 24 TCP flows (8 per client × 3 clients)
  - tcp_upload/tcp_download: 3 TCP flows (1 per client × 3 clients)
- **Client-level JFI** (`jfi_client_tcp_throughput`): Computed over 3 per-client aggregate throughputs
  - Measures fairness between the 3 users (C0, C1, C2)

Statistics: mean ± std across seeds.

### Example Output

```
=== Summary ===
  queue_disc    test  n_seeds  total_tcp_throughput_mbps_mean  ...  jfi_flow_tcp_throughput_mean  jfi_client_tcp_throughput_mean
0  PfifoFast  rrul         5                      9.82  ...               0.42                            0.65
1   FqCoDel   rrul         5                      9.95  ...               0.91                            0.95
2    FqPie    rrul         5                      9.93  ...               0.89                            0.92
3  FqCobalt   rrul         5                      9.94  ...               0.93                            0.96
```

## Key Implementation Details

### FlentApplication Usage
- Creates **one FlentApplication per client node** (3 total by default)
- Each targets its corresponding server node (client Ci → server Di)
- Automatically installs `PacketSink`, `BulkSendApplication`, `UdpEchoServer` on servers
- Uses fixed ports: TCP upload=9020, TCP download=9010, UDP echo=9000-9002
- Outputs **Flent-compatible JSON** with per-flow goodput, latency, loss time series

### FlentApplication Attribute Names (verified from TypeId)
| Attribute | Type | Example |
|-----------|------|---------|
| `HostAddress` | AddressValue | Server IP address |
| `TestName` | StringValue | `tcp_upload`, `tcp_download`, `rrul` |
| `OutputFilename` | StringValue | Output JSON path |
| `Length` | TimeValue | Simulation duration |
| `StepSize` | TimeValue | Goodput sampling interval |
| `LocalBindAddress` | AddressValue | Local bind address (optional) |
| `T0` | TimeValue | Start time offset (optional) |
| `UseWallClockT0` | BooleanValue | Use wall clock for T0 (optional) |

### Queue Disc Configuration
- Installed on **BOTH R1→R2 and R2→R1 egress interfaces** (bidirectional bottleneck)
- Buffer limit: **1000 packets** (typical for bufferbloat studies)
- All AQMs use **1024 hash buckets** (default) for flow separation
- DRR quantum: 1514 bytes (MTU)
- TypeId strings: `ns3::PfifoFastQueueDisc`, `ns3::FqCoDelQueueDisc`, `ns3::FqPieQueueDisc`, `ns3::FqCobaltQueueDisc`

### Reproducibility
- Fixed RNG seeds via `SeedManager::SetSeed()` and `SetRun()`
- Each (queue_disc, test, seed) combination is independent
- Run multiple seeds (5-10) for statistical confidence

### Trace Sources
- Queue disc `Drop` trace → packet drops
- Queue disc backlog (via `GetQueueDiscClassStats()`) → queue occupancy
- FlowMonitor → per-flow throughput, delay, jitter, loss (includes UDP)

## Expected Results (Hypothesis)

| Metric | PfifoFast | FqCoDel | FqPie | FqCobalt |
|--------|-----------|---------|-------|----------|
| **Throughput** | ~9.8 Mbps | ~9.95 Mbps | ~9.93 Mbps | ~9.94 Mbps |
| **Latency (rrul)** | **High** (bufferbloat) | Low (~5-10ms) | Low (~10-20ms) | Low (~5-15ms) |
| **Flow JFI (rrul)** | **Low** (~0.4) | High (~0.9) | High (~0.89) | Highest (~0.93) |
| **Client JFI (rrul)** | **Low** (~0.6) | High (~0.95) | High (~0.92) | Highest (~0.96) |
| **UDP RTT (rrul)** | **Very high** | Low | Low | Lowest |

PfifoFast fills the 1000-packet buffer → **bufferbloat** (high latency, unfair).
AQMs maintain shallow queues → **low latency, fair sharing**.

## References

- FlentApplication MR: https://gitlab.com/nsnam/ns-3-dev/-/merge_requests/2968
- FlentApplication branch: https://gitlab.com/k.kedar/ns-3-dev/-/tree/GSoC-2026-flent-application
- ns-3 Traffic Control docs: https://www.nsnam.org/docs/models/html/traffic-control.html
- Flent test suite: https://flent.org/
- CoDel: RFC 8289, PIE: RFC 8033, Cobalt: https://github.com/richb-hanover/cobalt

## License

Educational use (BE CSE Mini Project).