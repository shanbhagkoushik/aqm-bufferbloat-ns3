# API Uncertainties - Watch for Compile Errors

Based on reading the FlentApplication source from the GSoC-2026-flent-application branch, here are all APIs I used but could not 100% verify. Check these first when compiling.

## FlentApplication (from MR !2968)

### Header & Class
```cpp
#include "ns3/flent-application.h"  // <-- Verify exact path
// Class: ns3::FlentApplication : public Application
```

### Attributes (SetAttribute calls) - **HIGH RISK**
| Attribute Name | Type | My Usage | Source Evidence |
|----------------|------|----------|-----------------|
| `HostAddress` | `AddressValue` | `SetAttribute("HostAddress", AddressValue(serverAddr))` | Member `m_hostAddress` exists |
| `TestName` | `StringValue` | `SetAttribute("TestName", StringValue("rrul"))` | Member `m_testName` exists |
| `OutputFilename` | `StringValue` | `SetAttribute("OutputFilename", StringValue(...))` | Member `m_outputFilename` exists |
| `Length` | `TimeValue` | `SetAttribute("Length", TimeValue(Seconds(60)))` | Member `m_length` exists |
| `StepSize` | `TimeValue` | `SetAttribute("StepSize", TimeValue(Seconds(0.1)))` | Member `m_stepSize` exists |

**Uncertain**: Exact attribute string names (case-sensitive?). The source shows member variables but not the TypeId attribute registration.

### Methods
| Method | My Usage | Source Evidence |
|--------|----------|-----------------|
| `SetNode(Ptr<Node>)` | `flentApp->SetNode(leftClients.Get(i))` | Standard Application pattern |
| `GetTypeId()` | Not directly used | Static method declared |

### FlentApplication JSON Output Structure
Assumed from `ProcessRawValues()`:
```json
{
  "metadata": {"test_name": "rrul", "length": 60},
  "x_values": [...],
  "series": {
    "TCP upload BE": {"goodput": [...], "latency": [...], "loss": [...]},
    "TCP download BE": {"goodput": [...], "latency": [...], "loss": [...]},
    "UDP ping BE": {"rtt": [...], "loss": [...]}
  }
}
```
**Uncertain**: Exact flow name strings (e.g., "TCP upload BE" vs "TCP upload 1")

---

## Queue Disc Classes

### Headers
```cpp
#include "ns3/pfifo-fast-queue-disc.h"
#include "ns3/fq-codel-queue-disc.h"
#include "ns3/fq-pie-queue-disc.h"
#include "ns3/fq-cobalt-queue-disc.h"
```
**Uncertain**: Exact header paths (may be in `traffic-control/` subdirectory)

### Class Names
| Queue Disc | Class Name | Base |
|------------|------------|------|
| PfifoFast | `PfifoFastQueueDisc` | `QueueDisc` |
| FqCoDel | `FqCoDelQueueDisc` | `QueueDisc` |
| FqPie | `FqPieQueueDisc` | `QueueDisc` |
| FqCobalt | `FqCobaltQueueDisc` | `QueueDisc` |

**Uncertain**: Whether `FqCobaltQueueDisc` exists in this branch (may be newer)

### QueueDisc Statistics Methods
```cpp
// All assumed from ns-3 docs, not verified in this branch
Ptr<FqCoDelQueueDisc> fq = DynamicCast<FqCoDelQueueDisc>(qdisc);
fq->GetNPackets();   // Total enqueued
fq->GetNDrops();     // Total dropped
```
**Uncertain**: Method names - could be `GetNPackets()` / `GetNDrops()` or `GetNPackets()` / `GetNDrops()` or similar variants

---

## TrafficControlHelper
```cpp
TrafficControlHelper tch;
tch.SetRootQueueDisc("ns3::FqCoDelQueueDisc");  // TypeId string
tch.AddInternalQueues("ns3::DropTailQueue", "MaxSize", QueueSizeValue(QueueSize("1000p")));
QueueDiscContainer qdiscs = tch.Install(device);
Ptr<QueueDisc> qdisc = qdiscs.Get(0);
```
**Uncertain**: 
- Exact TypeId strings for each queue disc
- `AddInternalQueues()` signature
- Whether `QueueSize("1000p")` string parsing works

---

## Queue Size API
```cpp
QueueSize(QueueSizeUnit::PACKETS, 1000)
QueueSizeValue(QueueSize("1000p"))
```
**Uncertain**: Constructor signatures and string parsing

---

## Trace Sources
```cpp
qdisc->TraceConnectWithoutContext("Drop", MakeCallback(&QueueDiscDropTrace));
```
**Uncertain**: Trace source name - "Drop" vs "PacketDrop" vs "DropPacket"

---

## FlowMonitor
```cpp
FlowMonitorHelper flowmon;
Ptr<FlowMonitor> monitor = flowmon.InstallAll();
monitor->CheckForLostPackets();
Ptr<Ipv4FlowClassifier> classifier = DynamicCast<Ipv4FlowClassifier>(flowmon.GetClassifier());
FlowMonitor::FlowStatsContainer stats = monitor->GetFlowStats();
```
**Uncertain**: Standard ns-3 API, should work

---

## SeedManager
```cpp
SeedManager::SetSeed(params.seed);
SeedManager::SetRun(params.run);
```
**Uncertain**: Standard ns-3 API, should work

---

## CommandLine
```cpp
CommandLine cmd(__FILE__);
cmd.AddValue("queueDisc", "help text", params.queueDiscType);
cmd.Parse(argc, argv);
```
**Uncertain**: Standard ns-3 API, should work

---

## PointToPointHelper EnablePcap
```cpp
bottleneckLink.EnablePcapAll("prefix");
```
**Uncertain**: Standard ns-3 API, should work

---

## Priority Order for Fixing Compile Errors

1. **FlentApplication attributes** - Most likely to have wrong string names
2. **Queue disc class names/headers** - May differ in this branch
3. **Queue disc stats methods** - `GetNPackets()`/`GetNDrops()` may not exist
4. **Trace source name** - "Drop" may be wrong
5. **QueueSize API** - Constructor may differ

---

## Verification Commands (run on Ubuntu)

```bash
# Check FlentApplication header exists and attribute names
grep -n "TypeId.*FlentApplication" src/applications/model/flent-application.cc
grep -n "AddAttribute" src/applications/model/flent-application.cc

# Check queue disc class names
find . -name "*queue-disc*.h" | grep -E "(fq-codel|fq-pie|fq-cobalt|pfifo-fast)"

# Check QueueDisc stats methods
grep -n "GetNPackets\|GetNDrops" src/traffic-control/model/*.cc

# Check trace sources
grep -n "TraceSourceAccessor.*Drop" src/traffic-control/model/*.cc
```