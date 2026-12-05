# AGENTS.md — Guidelines for AI Agents Working on iptables-security-lab

## Project Context
This is a network security academic lab demonstrating Linux `iptables` packet filtering, stateful inspection, network segmentation, and security hardening using Podman rootless.

## Core Rules
1. **Never use privileged host modifications**: Do not modify host iptables, disable SELinux, or run containers as root on the host. Podman rootless must be preserved.
2. **Reproducibility**: All operations must be fully automatable via `Makefile` and Bash scripts in `scripts/`.
3. **No fabricated evidence**: Real test execution must be performed and recorded in `evidence/`.
4. **French Academic Report**: The academic report located at `docs/rapport.pdf` must remain professional, complete, and fully aligned with NIST SP 800-41 Rev.1, NIST SP 800-190, and CIS Controls v8.1.
