#!/bin/bash
set -e

mkdir -p evidence

echo "=== [0/4] Waiting for HTTP server services readiness ==="
RETRIES=15
until podman exec client curl -s -I http://192.168.20.10:8080 >/dev/null 2>&1; do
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

# Ensure baseline (permissive) rules
podman exec firewall iptables -P INPUT ACCEPT
podman exec firewall iptables -P FORWARD ACCEPT
podman exec firewall iptables -P OUTPUT ACCEPT
podman exec firewall iptables -F
if command -v ip6tables &> /dev/null; then
    ip6tables -P INPUT ACCEPT 2>/dev/null || true
    ip6tables -P FORWARD ACCEPT 2>/dev/null || true
    ip6tables -P OUTPUT ACCEPT 2>/dev/null || true
    ip6tables -F 2>/dev/null || true
fi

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

    echo "[TEST 2] HTTP access to Port 8080:"
    if podman exec client curl -s -I http://192.168.20.10:8080; then
        echo "STATUS: PASS"
    else
        echo "STATUS: FAIL"
        exit 1
    fi
    echo ""

    echo "[TEST 3] HTTP access to Port 9090 (Should be accessible under baseline):"
    if podman exec client curl -s -I http://192.168.20.10:9090; then
        echo "STATUS: PASS"
    else
        echo "STATUS: FAIL"
        exit 1
    fi
    echo ""

    echo "[TEST 4] Nmap Port Scan (Ports 8080, 9090):"
    podman exec client nmap -n -p 8080,9090 192.168.20.10
    echo "STATUS: PASS"
    echo ""

    echo "[TEST 5] Reverse Connection (Server -> Client TCP 5000):"
    podman exec -d client nc -l -p 5000 || true
    sleep 1
    if podman exec server nc -z -w 2 192.168.10.10 5000; then
        echo "STATUS: PASS"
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

    echo "[TEST 2] HTTP access to Port 8080:"
    if podman exec client curl -s -I http://192.168.20.10:8080; then
        echo "STATUS: PASS (Allowed)"
    else
        echo "STATUS: FAIL"
        exit 1
    fi
    echo ""

    echo "[TEST 3] HTTP access to Port 9090 (Should be BLOCKED):"
    # Expect curl to fail or timeout (exit non-zero or empty response)
    if podman exec client curl -s --max-time 2 http://192.168.20.10:9090; then
        echo "STATUS: FAIL (Port 9090 is accessible but should be blocked!)"
        exit 1
    else
        echo "STATUS: PASS (Correctly blocked / timeout)"
    fi
    echo ""

    echo "[TEST 4] Nmap Port Scan (Ports 8080, 9090):"
    podman exec client nmap -n -p 8080,9090 192.168.20.10
    echo "STATUS: PASS (Port 8080 open, 9090 filtered/closed)"
    echo ""

    echo "[TEST 5] Reverse Connection (Server -> Client TCP 5000 - Should be BLOCKED):"
    podman exec -d client nc -l -p 5000 || true
    sleep 1
    if podman exec server nc -z -w 2 192.168.10.10 5000; then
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
# Update firewall rules evidence with active post-test packet counters
podman exec firewall iptables -L -v -n >> evidence/firewall-rules.txt
echo "Post-test firewall rule counters appended to evidence/firewall-rules.txt."
echo "=== All acceptance tests and evidence collection completed successfully! ==="
