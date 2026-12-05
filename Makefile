.PHONY: all setup baseline harden test logs cleanup report

all: setup baseline test report

setup:
	@chmod +x scripts/*.sh
	./scripts/setup.sh

baseline:
	@echo "Applying baseline (permissive) rules..."
	podman exec firewall iptables -P INPUT ACCEPT
	podman exec firewall iptables -P FORWARD ACCEPT
	podman exec firewall iptables -P OUTPUT ACCEPT
	podman exec firewall iptables -F

harden:
	@echo "Applying hardened security rules..."
	podman cp firewall/secure.rules firewall:/tmp/secure.rules
	podman exec firewall bash /tmp/secure.rules

test:
	@chmod +x scripts/*.sh
	./scripts/test.sh

logs:
	podman logs --tail 50 firewall

report:
	@echo "Generating academic PDF report..."
	python3 docs/generate_pdf.py

cleanup:
	@chmod +x scripts/*.sh
	./scripts/cleanup.sh
