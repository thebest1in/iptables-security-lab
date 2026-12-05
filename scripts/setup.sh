#!/bin/bash
set -e

echo "=== [1/6] Cleaning up any existing lab containers & networks ==/lib"
./scripts/cleanup.sh || true

echo "=== [2/6] Creating Podman isolated internal networks ==="
podman network create net-client --subnet 192.168.10.0/24 --gateway 192.168.10.1 --internal
podman network create net-server --subnet 192.168.20.0/24 --gateway 192.168.20.1 --internal

echo "=== [3/6] Building container images ==="
podman build -t lab-client -f containers/client.Containerfile containers/
podman build -t lab-firewall -f containers/firewall.Containerfile containers/
podman build -t lab-server -f containers/server.Containerfile containers/

echo "=== [4/6] Starting Firewall container ==="
podman create --name firewall --net net-client --ip 192.168.10.2 --cap-add=NET_ADMIN --sysctl net.ipv4.ip_forward=1 lab-firewall
podman network connect --ip 192.168.20.2 net-server firewall
podman start firewall

echo "=== [5/6] Starting Client and Server containers ==="
podman run -d --name client --net net-client --ip 192.168.10.10 --cap-add=NET_RAW,NET_ADMIN lab-client
podman run -d --name server --net net-server --ip 192.168.20.10 --cap-add=NET_RAW,NET_ADMIN lab-server

echo "=== [6/6] Configuring routing (Default gateways via firewall) ==="
podman exec client ip route del default || true
podman exec client ip route add default via 192.168.10.2

podman exec server ip route del default || true
podman exec server ip route add default via 192.168.20.2

# Apply baseline (permissive) rules initially
echo "Applying baseline rules..."
podman exec firewall iptables -P INPUT ACCEPT
podman exec firewall iptables -P FORWARD ACCEPT
podman exec firewall iptables -P OUTPUT ACCEPT
podman exec firewall iptables -F

echo "=== Lab setup completed successfully! ==="
