# Project: AQM Algorithm Performance Analysis for Bufferbloat Mitigation

**BE CSE Mini Project** — Performance analysis of AQM algorithms for mitigating bufferbloat in TCP/UDP networks using ns-3 with FlentApplication.

## Topology

- **Dumbbell topology**: 3 Flent client nodes (C0-C2) on left, 3 server nodes (D0-D2) on right
- **Routers**: R1-R2 with one bottleneck link (10Mbps, 10ms)
- **Queue discs on BOTH bottleneck egress interfaces** (one per run):
  1. `PfifoFast` (baseline)
  2. `FqCoDel`
  3. `FqPie`
  4. `FqCobalt`
- Client Ci paired with server Di

## Traffic Generation

- **ONLY** use ns-3's `FlentApplication` — no `BulkSend`, `OnOff`, or any other generator
- **Scenarios** (from FlentApplication source):
  - `tcp_upload`: 1 TCP flow per client (client→server) — 3 TCP flows total
  - `tcp_download`: 1 TCP flow per client (server→client) — 3 TCP flows total
  - `rrul`: **8 TCP flows per client** (4 up + 4 down, DSCP BE/BK/CS5/EF) + **3 UDP echo flows per client** — **24 TCP + 9 UDP total**

## Metrics to Collect

1. **From Flent-compatible output**: throughput, latency, loss, Jain's fairness index
2. **From trace sources**: queue disc drops, backlog
3. **From FlowMonitor** (console output): UDP RTT, per-flow stats including reverse flows
4. **Two JFI metrics** (from Flent JSON):
   - **Flow-level JFI**: Fairness across all TCP flows (24 for rrul, 3 for single-flow tests)
   - **Client-level JFI**: Fairness across 3 per-client aggregate TCP throughputs (user fairness)

## ns-3 Requirement

- Must include `FlentApplication` (merged in master, or branch `GSoC-2026-flent-application` at `gitlab.com/k.kedar/ns-3-dev`)

## Rules for Development

- **I am on Windows** — you cannot compile or run anything
- I run the code on Ubuntu and paste back errors
- **Never guess ns-3 or FlentApplication APIs** — read the real source and examples on GitLab
- Tell me which commit you assumed when referencing APIs
- **Only the queue disc changes between runs**; use fixed seeds
- Provide CLI arguments for queue disc selection, test name, nClients
- **Comment code for beginners** (educational context)

## Verified APIs (from api_check_output.txt)

### FlentApplication Attributes (exact TypeId strings)
- `TestName` (StringValue)
- `Length` (TimeValue)
- `HostAddress` (AddressValue)
- `LocalBindAddress` (AddressValue)
- `OutputFilename` (StringValue)
- `T0` (TimeValue)
- `UseWallClockT0` (BooleanValue)
- `StepSize` (TimeValue)

### FlentApplication JSON Flow Names
- **tcp_upload/tcp_download**: `"TCP upload"`, `"TCP download"` (no DSCP)
- **rrul**: `"TCP upload BE"`, `"TCP download BE"`, `"TCP upload BK"`, `"TCP download BK"`, `"TCP upload CS5"`, `"TCP download CS5"`, `"TCP upload EF"`, `"TCP download EF"`
- **No UDP flows in JSON** (UDP echo RTT not tracked separately)

### Queue Discs (all exist in ns-3 master)
- `PfifoFastQueueDisc` (header: `pfifo-fast-queue-disc.h`)
- `FqCoDelQueueDisc` (header: `fq-codel-queue-disc.h`)
- `FqPieQueueDisc` (header: `fq-pie-queue-disc.h`)
- `FqCobaltQueueDisc` (header: `fq-cobalt-queue-disc.h`)
- TypeId strings: `ns3::PfifoFastQueueDisc`, `ns3::FqCoDelQueueDisc`, `ns3::FqPieQueueDisc`, `ns3::FqCobaltQueueDisc`

### QueueDisc Methods
- `GetNPackets()` — base class method ✓
- `GetNDrops()` — **DOES NOT EXIST** ✗
- Drop trace source: `"Drop"` ✓

### TrafficControlHelper
- `SetRootQueueDisc("ns3::TypeId")` ✓
- `AddInternalQueues("ns3::DropTailQueue", "MaxSize", QueueSizeValue(...))` ✓

### QueueSize
- `QueueSize(QueueSizeUnit::PACKETS, 1000)` ✓
- `QueueSize("1000p")` ✓

## Workflow

1. Read FlentApplication source from the GitLab branch to understand supported tests
2. Write simulation script with CLI args for queue disc selection, test, nClients
3. Run each queue disc variant (PfifoFast, FqCoDel, FqPie, FqCobalt)
4. Collect metrics via Flent output + trace sources
5. Analyze and compare results

## Reference Links

- ns-3 FlentApplication MR: https://gitlab.com/nsnam/ns-3-dev/-/merge_requests/2968
- FlentApplication branch: https://gitlab.com/k.kedar/ns-3-dev/-/tree/GSoC-2026-flent-application