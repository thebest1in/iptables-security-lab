#!/bin/bash
set -euo pipefail

mkdir -p evidence

echo "=== [0/4] Waiting for HTTP server services readiness ==="
RETRIES=15
until podman exec client curl -s --max-time 2 -I http://192.168.20.10:8080 >/dev/null 2>&1; do
    RETRIES=$((RETRIES - 1))
    if [ $RETRIES -le 0 ]; then
        echo "ERROR: Server HTTP services did not start in time."
        exit 1
    fi
    sleep 1
done
echo "Server HTTP services are up and responding."

echo "=================================================="
echo "=== PHASE 1: Baseline Testing (Permissive)      ==="
echo "=================================================="

# Ensure baseline (permissive) rules inside firewall container only
podman exec firewall iptables -P INPUT ACCEPT
podman exec firewall iptables -P FORWARD ACCEPT
podman exec firewall iptables -P OUTPUT ACCEPT
podman exec firewall iptables -F
podman exec firewall bash -c "if command -v ip6tables &> /dev/null; then ip6tables -P INPUT ACCEPT; ip6tables -P FORWARD ACCEPT; ip6tables -P OUTPUT ACCEPT; ip6tables -F; fi"

{
    echo "=== LAB TESTS BEFORE FIREWALL HARDENING (BASELINE) ==="
    echo "Date: $(date)"
    echo ""

    echo "[TEST 1] ICMP Ping (Client -> Server):"
    if podman exec client ping -c 3 192.168.20.10; then
        echo "STATUS: PASS"
    else
        echo "STATUS: FAIL"
        exit 1
    fi
    echo ""

    echo "[TEST 2] HTTP access to Port 8080 (Assert HTTP 200):"
    HTTP_OUT=$(podman exec client curl -s --max-time 3 -I http://192.168.20.10:8080)
    echo "$HTTP_OUT"
    if echo "$HTTP_OUT" | grep -q "200 OK"; then
        echo "STATUS: PASS (HTTP 200 OK verified)"
    else
        echo "STATUS: FAIL"
        exit 1
    fi
    echo ""

    echo "[TEST 3] HTTP access to Port 9090 (Assert HTTP 200 under baseline):"
    HTTP_9090=$(podman exec client curl -s --max-time 3 -I http://192.168.20.10:9090)
    echo "$HTTP_9090"
    if echo "$HTTP_9090" | grep -q "200 OK"; then
        echo "STATUS: PASS (HTTP 200 OK verified)"
    else
        echo "STATUS: FAIL"
        exit 1
    fi
    echo ""

    echo "[TEST 4] Nmap Port Scan (Ports 8080, 9090):"
    NMAP_OUT=$(podman exec client nmap -n -p 8080,9090 192.168.20.10)
    echo "$NMAP_OUT"
    if echo "$NMAP_OUT" | grep -q '8080/tcp open' && echo "$NMAP_OUT" | grep -q '9090/tcp open'; then
        echo "STATUS: PASS (Both ports open)"
    else
        echo "STATUS: FAIL"
        exit 1
    fi
    echo ""

    echo "[TEST 5] Reverse Connection (Server -> Client TCP 5000):"
    podman exec -d client nc -l -p 5000 || true
    sleep 1
    if podman exec server nc -z -w 2 192.168.10.10 5000; then
        echo "STATUS: PASS (Reverse connection established)"
    else
        echo "STATUS: FAIL"
        exit 1
    fi
    echo ""

} > evidence/before.txt

echo "Baseline tests completed successfully. Saved to evidence/before.txt."

echo "=================================================="
echo "=== PHASE 2: Applying Firewall Hardening        ==="
echo "=================================================="

podman cp firewall/secure.rules firewall:/tmp/secure.rules
podman exec firewall bash /tmp/secure.rules

# Collect initial firewall rules and counters
podman exec firewall iptables -L -v -n > evidence/firewall-rules.txt
echo "Firewall rules and counters saved to evidence/firewall-rules.txt."

echo "=================================================="
echo "=== PHASE 3: Hardened Testing (Secure Policy)   ==="
echo "=================================================="

{
    echo "=== LAB TESTS AFTER FIREWALL HARDENING (SECURE) ==="
    echo "Date: $(date)"
    echo ""

    echo "[TEST 1] ICMP Ping (Client -> Server):"
    if podman exec client ping -c 3 192.168.20.10; then
        echo "STATUS: PASS (Allowed)"
    else
        echo "STATUS: FAIL"
        exit 1
    fi
    echo ""

    echo "[TEST 2] HTTP access to Port 8080 (Assert HTTP 200):"
    HTTP_SECURE=$(podman exec client curl -s --max-time 3 -I http://192.168.20.10:8080)
    echo "$HTTP_SECURE"
    if echo "$HTTP_SECURE" | grep -q "200 OK"; then
        echo "STATUS: PASS (Allowed - HTTP 200 OK)"
    else
        echo "STATUS: FAIL"
        exit 1
    fi
    echo ""

    echo "[TEST 3] HTTP access to Port 9090 (Should be BLOCKED):"
    CURL_EXIT=0
    podman exec client curl -s --max-time 2 http://192.168.20.10:9090 || CURL_EXIT=$?
    if [ $CURL_EXIT -eq 0 ]; then
        echo "STATUS: FAIL (Port 9090 is accessible but should be blocked!)"
        exit 1
    else
        echo "STATUS: PASS (Correctly blocked / timeout, curl exit code: $CURL_EXIT)"
    fi
    echo ""

    echo "[TEST 4] Nmap Port Scan (Ports 8080, 9090):"
    NMAP_SECURE=$(podman exec client nmap -n -p 8080,9090 192.168.20.10)
    echo "$NMAP_SECURE"
    if echo "$NMAP_SECURE" | grep -q '8080/tcp open' && echo "$NMAP_SECURE" | grep -q '9090/tcp.*filtered'; then
        echo "STATUS: PASS (8080 open, 9090 filtered)"
    else
        echo "STATUS: FAIL (Nmap port state assertion failed)"
        exit 1
    fi
    echo ""

    echo "[TEST 5] Reverse Connection (Server -> Client TCP 5000 - Should be BLOCKED):"
    podman exec -d client nc -l -p 5000 || true
    sleep 1
    NC_EXIT=0
    podman exec server nc -z -w 2 192.168.10.10 5000 || NC_EXIT=$?
    if [ $NC_EXIT -eq 0 ]; then
        echo "STATUS: FAIL (Reverse connection succeeded but should be blocked!)"
        exit 1
    else
        echo "STATUS: PASS (Correctly blocked by firewall)"
    fi
    echo ""

} > evidence/after.txt

echo "Hardened tests completed successfully. Saved to evidence/after.txt."

echo "=================================================="
echo "=== PHASE 4: Evidence & Counter Collection      ==="
echo "=================================================="
# Update firewall rules evidence with active post-test packet counters and verify DROP counter increases
echo "" >> evidence/firewall-rules.txt
echo "=== POST-TEST IPTABLES COUNTERS ===" >> evidence/firewall-rules.txt
podman exec firewall iptables -L -v -n >> evidence/firewall-rules.txt

# Verify that DROP counter for port 9090 increased (extracting packet count from the line immediately following or containing DROP target for port 9090)
DROP_PACKETS=$(podman exec firewall iptables -L FORWARD -v -n | grep -A 1 'dpt:9090.*LOG' | tail -n 1 | awk '{print $1}')
DROP_PACKETS=${DROP_PACKETS:-0}
echo "Verified DROP packet counter for port 9090: $DROP_PACKETS"
if [ "$DROP_PACKETS" -le 0 ]; then
    echo "ERROR: DROP counter for port 9090 is 0."
    exit 1
fi

echo "=== All acceptance tests and evidence collection completed successfully! ==="
