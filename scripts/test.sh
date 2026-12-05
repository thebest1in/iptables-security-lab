#!/bin/bash
set -e

mkdir -p evidence

echo "=================================================="
echo "=== PHASE 1: Testing BEFORE Firewall Hardening ==="
echo "=================================================="

{
    echo "=== LAB TESTS BEFORE FIREWALL HARDENING ==="
    echo "Date: $(date)"
    echo ""

    echo "1. Testing Ping from Client to Server:"
    podman exec client ping -c 3 192.168.20.10 || echo "Ping failed"
    echo ""

    echo "2. Testing HTTP access to Port 8080 (Should succeed):"
    podman exec client curl -s -I http://192.168.20.10:8080 || echo "HTTP 8080 failed"
    echo ""

    echo "3. Testing HTTP access to Port 9090 (Should succeed under baseline):"
    podman exec client curl -s -I http://192.168.20.10:9090 || echo "HTTP 9090 failed"
    echo ""

    echo "4. Testing Nmap port scan from Client to Server:"
    podman exec client nmap -n -p 8080,9090 192.168.20.10 || echo "Nmap failed"
    echo ""

    echo "5. Testing Reverse Connection (Server initiating connection to Client - Should succeed under baseline):"
    # Start a background listener on client for 3 seconds
    podman exec -d client nc -l -p 5000 || true
    sleep 1
    podman exec server nc -z -w 2 192.168.10.10 5000 || echo "Reverse connection test failed"
    echo ""

} > evidence/before.txt

echo "Baseline tests completed. Output saved to evidence/before.txt."

echo "=================================================="
echo "=== APPLYING SECURE FIREWALL RULES (HARDENING) ==="
echo "=================================================="

# Copy secure rules into firewall container and execute
podman cp firewall/secure.rules firewall:/tmp/secure.rules
podman exec firewall bash /tmp/secure.rules

# Save firewall rules and counters
podman exec firewall iptables -L -v -n > evidence/firewall-rules.txt
echo "Firewall rules saved to evidence/firewall-rules.txt."

echo "=================================================="
echo "=== PHASE 2: Testing AFTER Firewall Hardening ==="
echo "=================================================="

{
    echo "=== LAB TESTS AFTER FIREWALL HARDENING (SECURE) ==="
    echo "Date: $(date)"
    echo ""

    echo "1. Testing Ping from Client to Server (Should succeed):"
    podman exec client ping -c 3 192.168.20.10 || echo "Ping failed"
    echo ""

    echo "2. Testing HTTP access to Port 8080 (Should succeed):"
    podman exec client curl -s -I http://192.168.20.10:8080 || echo "HTTP 8080 failed"
    echo ""

    echo "3. Testing HTTP access to Port 9090 (Should be BLOCKED):"
    podman exec client curl -s --max-time 3 http://192.168.20.10:9090 || echo "HTTP 9090 correctly blocked/timeout"
    echo ""

    echo "4. Testing Nmap port scan from Client to Server:"
    podman exec client nmap -n -p 8080,9090 192.168.20.10 || echo "Nmap completed"
    echo ""

    echo "5. Testing Reverse Connection (Server initiating connection to Client - Should be BLOCKED):"
    podman exec -d client nc -l -p 5000 || true
    sleep 1
    podman exec server nc -z -w 2 192.168.10.10 5000 || echo "Reverse connection correctly blocked"
    echo ""

} > evidence/after.txt

echo "Hardened tests completed. Output saved to evidence/after.txt."
echo "=== All tests and evidence collection completed successfully! ==="
