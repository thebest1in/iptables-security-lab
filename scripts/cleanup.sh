#!/bin/bash
echo "Stopping and removing lab containers..."
podman rm -f client firewall server 2>/dev/null || true

echo "Removing lab networks..."
podman network rm net-client net-server 2>/dev/null || true

echo "Cleanup completed."
