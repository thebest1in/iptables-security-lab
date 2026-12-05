<div align="center">

# 🛡️ IPTABLES SECURITY LAB

**Advanced Network Segmentation · Stateful Netfilter Filtering · Linux Hardening**

![Podman Rootless](https://img.shields.io/badge/Podman-Rootless-892CA0?style=for-the-badge&logo=podman&logoColor=white)
![Linux Netfilter](https://img.shields.io/badge/Linux-Netfilter-FCC624?style=for-the-badge&logo=linux&logoColor=black)
![iptables-nft](https://img.shields.io/badge/Firewall-iptables_nft-243B53?style=for-the-badge)
![Bash Automation](https://img.shields.io/badge/Automation-Bash_%2F_Makefile-4EAA25?style=for-the-badge&logo=gnubash&logoColor=white)
![NIST & CIS](https://img.shields.io/badge/Compliance-NIST_SP_800--41_%7C_CIS_v8.1-2563EB?style=for-the-badge)

*Practical Work — Network Security and Mobility*  
**Engineering Cycle · Cyber Security & Cloud Computing Specialty**

[Architecture & Topology](#-architecture-and-topology) • [Filtering Matrix](#-filtering-matrix-and-security-policy) • [Quick Start](#-quick-start-and-automation) • [Validation & Proofs](#-validation-and-test-scenarios) • [Standards & Compliance](#-security-standards--compliance)

</div>

---

## 🧭 1. Project Overview

This repository provides a **local, containerized, and fully reproducible network security laboratory**. It implements a rigorous Linux firewall based on `iptables-nft` and connection tracking (`conntrack`), interconnecting two isolated network zones via **Podman rootless**.

### Operational Problem
In a multi-tier architecture, how can we isolate sensitive zones, enforce the **default-deny** principle, strictly allow essential business traffic (e.g., HTTP on specific ports), and prevent any unauthorized bouncing or unsolicited incoming connections?

### Educational & Technical Objectives
1. **Netfilter Mastery:** Manipulation of tables and chains (`INPUT`, `OUTPUT`, `FORWARD`) alongside connection states (`ESTABLISHED`, `RELATED`, `INVALID`).
2. **Network Segmentation:** Creation of isolated subnets without publishing ports on the host, ensuring no traffic bypasses the central firewall.
3. **Audit & Hardening:** Methodical comparison between a permissive configuration (baseline) and a hardened security policy.
4. **Traceability & Evidence:** Automatic generation of timestamped execution reports compliant with academic requirements.

---

## 📐 2. Architecture and Topology

The laboratory deploys three interconnected containers via dedicated internal Podman networks, completely isolating test traffic from the host physical interface.

```mermaid
graph TB
    subgraph Host ["Linux Host — Podman Rootless Environment"]
        direction TB
        
        subgraph NetClient ["Client Zone (10.77.10.0/24)"]
            Client["<b>fwlab-client</b><br/>IP: 10.77.10.10<br/>Tools: curl, nmap, ping"]
        end

        subgraph Firewall ["Central Router / Firewall"]
            FW["<b>fwlab-firewall</b><br/>Eth0: 10.77.10.254<br/>Eth1: 10.77.20.254<br/>Engine: iptables-nft + conntrack"]
        end

        subgraph NetServer ["Server Zone (10.77.20.0/24)"]
            Server["<b>fwlab-server</b><br/>IP: 10.77.20.10<br/>Services: HTTP :8080 & :9090"]
        end

        Client <-->|"Static Routing<br/>Internal Interface 1"| FW
        FW -->|"Stateful Filtering<br/>Internal Interface 2"| Server
    end

    style Host fill:#f8fafc,stroke:#cbd5e1,stroke-width:2px
    style NetClient fill:#eff6ff,stroke:#3b82f6,stroke-width:2px
    style Firewall fill:#fef3c7,stroke:#f59e0b,stroke-width:2px
    style NetServer fill:#f0fdf4,stroke:#22c55e,stroke-width:2px
    style Client fill:#ffffff,stroke:#1d4ed8,stroke-width:1px
    style FW fill:#ffffff,stroke:#b45309,stroke-width:2px
    style Server fill:#ffffff,stroke:#15803d,stroke-width:1px
```

### Component Specifications

| Component | Primary Role | IPv4 Address | Network Interfaces |
| :--- | :--- | :--- | :--- |
| **`fwlab-client`** | Test traffic generation & audit probes | `10.77.10.10/24` | Connected to client network only |
| **`fwlab-firewall`** | Inter-VLAN routing, stateful filtering & accounting | `10.77.10.254` / `10.77.20.254` | Connected to both networks (Central Bridge) |
| **`fwlab-server`** | Hosting business & web applications | `10.77.20.10/24` | Connected to server network only |

---

## 🔒 3. Filtering Matrix and Security Policy

The table below summarizes the transition between the permissive initial configuration (*Baseline*) and the hardened reference configuration (*Hardened*).

| Network Flow / Use Case | Protocol / Port | Baseline Policy | Hardened Policy (Secure) | Technical Justification & State |
| :--- | :--- | :--- | :--- | :--- |
| **Global FORWARD Policy** | All traffic | `ACCEPT` | **`DROP`** | Strict enforcement of the default-deny principle. |
| **Invalid Connections** | All packets | `ACCEPT` | **`DROP`** | Immediately drops corrupted or out-of-context packets. |
| **Established / Related Traffic** | `ESTABLISHED, RELATED` | `ACCEPT` | **`ACCEPT`** | Allows legitimate return flows without reopening ports. |
| **Client → Business Web Server** | TCP `8080` | `ACCEPT` | **`ACCEPT`** | Authorizes access to the permitted application service. |
| **Client → Secondary Web Server** | TCP `9090` | `ACCEPT` | **`DROP` (Filtered)** | Blocks access to unauthorized or administrative services. |
| **Network Diagnostics (Ping)** | ICMP (Echo Request) | `ACCEPT` | **`ACCEPT`** | Restricted to explicitly required diagnostic types. |
| **Reverse Connection (Server → Client)**| TCP (Unsolicited SYN)| `ACCEPT` | **`DROP`** | Prevents an attacker from pivoting from the server to the client. |

### Packet Decision Diagram (`FORWARD`)

```mermaid
flowchart TD
    Start([Packet enters FORWARD]) --> StateCheck{Conntrack State?}
    
    StateCheck -->|INVALID| Drop1[❌ DROP + Increment Counter]
    StateCheck -->|ESTABLISHED / RELATED| Accept1[✅ ACCEPT Established Flow]
    StateCheck -->|NEW / Other| RuleCheck{Business Rule Validated?}
    
    RuleCheck -->|TCP 8080 or Allowed ICMP| Accept2[✅ ACCEPT Permitted Connection]
    RuleCheck -->|TCP 9090 or Other Port| Drop2[❌ DROP / REJECT Unauthorized Packet]

    style Start fill:#e2e8f0,stroke:#475569,stroke-width:2px
    style StateCheck fill:#fef9c3,stroke:#ca8a04,stroke-width:2px
    style RuleCheck fill:#fef9c3,stroke:#ca8a04,stroke-width:2px
    style Drop1 fill:#fee2e2,stroke:#dc2626,stroke-width:2px
    style Drop2 fill:#fee2e2,stroke:#dc2626,stroke-width:2px
    style Accept1 fill:#dcfce7,stroke:#16a34a,stroke-width:2px
    style Accept2 fill:#dcfce7,stroke:#16a34a,stroke-width:2px
```

---

## 🚀 4. Quick Start and Automation

### System Prerequisites
- Compatible Linux host (e.g., Fedora, Bazzite, RHEL, or Ubuntu with Netavark backend).
- **Podman** (rootless mode, verified via `podman info --format '{{.Host.Security.Rootless}}'`).
- **GNU Make** and **Bash**.

### Available Makefile Targets

The project is fully managed through a unified `Makefile`:

```bash
make setup      # 1. Creates Podman networks and deploys containers
make baseline   # 2. Applies the permissive reference policy
make test       # 3. Runs the test suite and logs evidence
make harden     # 4. Applies the hardened firewall rules
make test       # 5. Re-runs tests to validate blocking behavior
make report     # 6. Generates the complete academic PDF report (ReportLab)
make all        # Runs the entire pipeline (setup -> harden -> test -> report)
make cleanup    # Cleans up all lab containers and networks
```

---

## 📊 5. Validation and Test Scenarios

Functional tests systematically compare behavior before and after applying hardening.

| Scenario ID | Test Description | Baseline Expected | Hardened Expected | Observed Status |
| :--- | :--- | :--- | :--- | :--- |
| **T01** | HTTP Access Port `8080` | `HTTP 200 OK` | `HTTP 200 OK` | ✅ **PASS** |
| **T02** | HTTP Access Port `9090` | `HTTP 200 OK` | `Timeout / Filtered` | ✅ **PASS** |
| **T03** | Ping Connectivity Test | `0% packet loss` | `0% packet loss` | ✅ **PASS** |
| **T04** | Connection Initiated from Server to Client | Established | Blocked | ✅ **PASS** |
| **T05** | Nmap Port Scan (`8080` & `9090`) | Both open | `8080` open, `9090` filtered | ✅ **PASS** |

---

## 🏛️ 6. Security Standards & Compliance

The laboratory aligns with international security frameworks to structure its defense-in-depth approach:

| Standard / Framework | Requirement / Recommendation | Implementation in Lab |
| :--- | :--- | :--- |
| **NIST SP 800-41 Rev. 1** | Stateful filtering policies and default-deny | Use of `conntrack` and final `DROP` rule on `FORWARD`. |
| **NIST SP 800-190** | Container security & privilege separation | Exclusive use of Podman rootless, network namespace isolation. |
| **CIS Controls v8.1 (Ctrl 4)** | Secure configuration and asset management | Rigorous documentation of firewall rules and full traceability. |
| **CIS Controls v8.1 (Ctrl 12)** | Network architecture and segmentation | Strict partitioning into two virtual VLANs interconnected via a filtering router. |

---

## 📁 7. Repository Structure

```text
iptables-security-lab/
├── README.md               # Detailed technical documentation
├── Makefile                # Global laboratory automation
├── containers/
│   ├── client.Containerfile # Test client image (curl, nmap, iputils)
│   ├── firewall.Containerfile# Firewall image (iptables, conntrack, iproute2)
│   ├── server.Containerfile # Application server image
│   └── server.py           # Multi-port HTTP script (8080 & 9090)
├── firewall/
│   ├── baseline.rules      # Permissive reference rules
│   └── secure.rules        # Hardened rules (Default-deny)
├── scripts/
│   ├── setup.sh            # Podman network and container deployment
│   ├── test.sh             # Probe execution and evidence collection
│   └── cleanup.sh          # Laboratory resource cleanup
├── evidence/               # Timestamped evidence logs (generated)
│   ├── before.txt          # Results in baseline mode
│   ├── after.txt           # Results in hardened mode
│   └── firewall-rules.txt  # iptables rules state and counters
└── docs/
    └── rapport.pdf         # Complete academic report generated via ReportLab
```

---

<div align="center">

**Network Security Lab · Academic Project**  
*Secure by design — Test before trust — Evidence over assumptions*

</div>
