#!/bin/bash
# =============================================================================
# API Verification Script
# Runs all grep/find checks from API_UNCERTAINTIES.md
# Must be run from ns-3 root folder (where src/ exists)
# Output written to api_check_output.txt
# =============================================================================

set -euo pipefail

OUTPUT_FILE="api_check_output.txt"
NS3_ROOT="$(pwd)"

# Clear output file
> "$OUTPUT_FILE"

# Helper function to run a check with heading
run_check() {
    local heading="$1"
    local command="$2"
    echo "" >> "$OUTPUT_FILE"
    echo "======================================================================" >> "$OUTPUT_FILE"
    echo "CHECK: $heading" >> "$OUTPUT_FILE"
    echo "COMMAND: $command" >> "$OUTPUT_FILE"
    echo "======================================================================" >> "$OUTPUT_FILE"
    echo "" >> "$OUTPUT_FILE"
    eval "$command" >> "$OUTPUT_FILE" 2>&1 || true
    echo "" >> "$OUTPUT_FILE"
}

echo "Starting API verification from: $NS3_ROOT"
echo "Output will be written to: $OUTPUT_FILE"
echo ""

# Verify we're in ns-3 root
if [[ ! -d "src" ]]; then
    echo "ERROR: 'src' directory not found. Run this script from ns-3 root folder."
    exit 1
fi

# =============================================================================
# 1. FlentApplication header and TypeId
# =============================================================================
run_check "FluentApplication TypeId registration" \
    'grep -n "TypeId.*FlentApplication" src/applications/model/flent-application.cc'

run_check "FluentApplication AddAttribute calls (attribute names)" \
    'grep -n "AddAttribute" src/applications/model/flent-application.cc'

# =============================================================================
# 2. FlentApplication header file location
# =============================================================================
run_check "FluentApplication header file location" \
    'find . -name "flent-application.h" -type f'

# =============================================================================
# 3. FlentApplication ProcessRawValues / JSON output structure
# =============================================================================
run_check "FluentApplication ProcessRawValues method" \
    'grep -n "ProcessRawValues" src/applications/model/flent-application.cc'

run_check "FluentApplication series/flow names in JSON output" \
    'grep -n -E "(TCP upload|TCP download|UDP ping)" src/applications/model/flent-application.cc'

# =============================================================================
# 4. Queue Disc header files
# =============================================================================
run_check "Queue disc header files (all)" \
    'find . -name "*queue-disc*.h" -type f | sort'

run_check "Queue disc header files (fq-codel, fq-pie, fq-cobalt, pfifo-fast)" \
    'find . -name "*queue-disc*.h" -type f | grep -E "(fq-codel|fq-pie|fq-cobalt|pfifo-fast)"'

# =============================================================================
# 5. Queue Disc class names in headers
# =============================================================================
run_check "PfifoFastQueueDisc class definition" \
    'grep -rn "class PfifoFastQueueDisc" src/traffic-control/'

run_check "FqCoDelQueueDisc class definition" \
    'grep -rn "class FqCoDelQueueDisc" src/traffic-control/'

run_check "FqPieQueueDisc class definition" \
    'grep -rn "class FqPieQueueDisc" src/traffic-control/'

run_check "FqCobaltQueueDisc class definition" \
    'grep -rn "class FqCobaltQueueDisc" src/traffic-control/'

# =============================================================================
# 6. QueueDisc statistics methods (GetNPackets, GetNDrops)
# =============================================================================
run_check "QueueDisc GetNPackets method" \
    'grep -rn "GetNPackets" src/traffic-control/model/*.cc src/traffic-control/model/*.h'

run_check "QueueDisc GetNDrops method" \
    'grep -rn "GetNDrops" src/traffic-control/model/*.cc src/traffic-control/model/*.h'

# =============================================================================
# 7. Trace sources (Drop)
# =============================================================================
run_check "QueueDisc Drop trace source" \
    'grep -rn "TraceSourceAccessor.*Drop" src/traffic-control/model/*.cc src/traffic-control/model/*.h'

run_check "All Drop trace sources in traffic-control" \
    'grep -rn "\"Drop\"" src/traffic-control/model/*.cc src/traffic-control/model/*.h'

# =============================================================================
# 8. TrafficControlHelper usage patterns
# =============================================================================
run_check "TrafficControlHelper SetRootQueueDisc usage examples" \
    'grep -rn "SetRootQueueDisc" src/traffic-control/helper/*.cc src/traffic-control/helper/*.h'

run_check "TrafficControlHelper AddInternalQueues usage examples" \
    'grep -rn "AddInternalQueues" src/traffic-control/helper/*.cc src/traffic-control/helper/*.h'

# =============================================================================
# 9. QueueSize API
# =============================================================================
run_check "QueueSize constructor (PACKETS)" \
    'grep -rn "QueueSize(QueueSizeUnit::PACKETS" src/traffic-control/ src/network/'

run_check "QueueSize string parsing (1000p)" \
    'grep -rn "QueueSize(\"1000p\")\|QueueSize(\"[0-9]*p\")" src/'

# =============================================================================
# 10. Standard ns-3 APIs (verify they exist)
# =============================================================================
run_check "SeedManager::SetSeed" \
    'grep -rn "SetSeed" src/core/model/seed-manager.cc'

run_check "SeedManager::SetRun" \
    'grep -rn "SetRun" src/core/model/seed-manager.cc'

run_check "CommandLine AddValue" \
    'grep -rn "AddValue" src/core/helper/command-line.cc | head -5'

run_check "PointToPointHelper EnablePcapAll" \
    'grep -rn "EnablePcapAll" src/point-to-point/helper/*.cc'

# =============================================================================
# 11. FlentApplication member variables (to confirm attribute names)
# =============================================================================
run_check "FluentApplication member variables (m_hostAddress, m_testName, etc.)" \
    'grep -n "m_hostAddress\|m_testName\|m_outputFilename\|m_length\|m_stepSize" src/applications/model/flent-application.h'

# =============================================================================
# 12. FlentApplication trace callback methods
# =============================================================================
run_check "FluentApplication TraceSentPacket callback" \
    'grep -n "TraceSentPacket" src/applications/model/flent-application.cc'

run_check "FluentApplication TraceReceivedPacket callback" \
    'grep -n "TraceReceivedPacket" src/applications/model/flent-application.cc'

run_check "FluentApplication TraceReceivedUdpPing callback" \
    'grep -n "TraceReceivedUdpPing" src/applications/model/flent-application.cc'

# =============================================================================
# 13. FlentApplication port constants
# =============================================================================
run_check "FluentApplication DEFAULT_PORT and port usage" \
    'grep -n "DEFAULT_PORT\|basePort" src/applications/model/flent-application.cc'

# =============================================================================
# Summary
# =============================================================================
echo "" >> "$OUTPUT_FILE"
echo "======================================================================" >> "$OUTPUT_FILE"
echo "VERIFICATION COMPLETE" >> "$OUTPUT_FILE"
echo "Output saved to: $OUTPUT_FILE" >> "$OUTPUT_FILE"
echo "======================================================================" >> "$OUTPUT_FILE"

echo ""
echo "======================================================================"
echo "VERIFICATION COMPLETE"
echo "Output saved to: $NS3_ROOT/$OUTPUT_FILE"
echo "======================================================================"
echo ""
echo "Review the output file for:"
echo "  - FlentApplication attribute names (exact strings)"
echo "  - Queue disc class names and header paths"
echo "  - GetNPackets/GetNDrops method names"
echo "  - Drop trace source name"
echo "  - QueueSize API signatures"
echo ""
echo "Quick summary of key findings:"
echo ""

# Quick summary
echo "--- FlentApplication Attributes ---"
grep -n "AddAttribute" src/applications/model/flent-application.cc 2>/dev/null | head -10 || echo "  (file not found or no matches)"

echo ""
echo "--- Queue Disc Classes ---"
for cls in PfifoFastQueueDisc FqCoDelQueueDisc FqPieQueueDisc FqCobaltQueueDisc; do
    if grep -rn "class $cls" src/traffic-control/ >/dev/null 2>&1; then
        echo "  $cls: FOUND"
    else
        echo "  $cls: NOT FOUND"
    fi
done

echo ""
echo "--- GetNPackets/GetNDrops ---"
grep -rn "GetNPackets\|GetNDrops" src/traffic-control/model/*.cc 2>/dev/null | head -5 || echo "  (no matches)"

echo ""
echo "--- Drop Trace Source ---"
grep -rn "TraceSourceAccessor.*Drop" src/traffic-control/model/*.cc 2>/dev/null | head -3 || echo "  (no matches)"