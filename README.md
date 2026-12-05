<div align="center">

# 🛡️ IPTABLES SECURITY LAB

**Segmentation Réseau Avancée · Filtrage Stateful Netfilter · Durcissement Linux**

![Podman Rootless](https://img.shields.io/badge/Podman-Rootless-892CA0?style=for-the-badge&logo=podman&logoColor=white)
![Linux Netfilter](https://img.shields.io/badge/Linux-Netfilter-FCC624?style=for-the-badge&logo=linux&logoColor=black)
![iptables-nft](https://img.shields.io/badge/Firewall-iptables_nft-243B53?style=for-the-badge)
![Bash Automation](https://img.shields.io/badge/Automation-Bash_%2F_Makefile-4EAA25?style=for-the-badge&logo=gnubash&logoColor=white)
![NIST & CIS](https://img.shields.io/badge/Compliance-NIST_SP_800--41_%7C_CIS_v8.1-2563EB?style=for-the-badge)

*Travaux Pratiques — Sécurité des Réseaux et Mobilité*  
**Cycle Ingénieur · Spécialité Cyber Security & Cloud Computing**

[Architecture & Topologie](#-architecture-et-topologie) • [Matrice de Flux](#-matrice-de-filtrage-et-politique-de-sécurité) • [Démarrage Rapide](#-démarrage-rapide-et-automatisation) • [Validation & Preuves](#-validation-et-scénarios-de-test) • [Conformité & Référentiels](#-référentiels-de-sécurité--conformité)

</div>

---

## 🧭 1. Présentation du Projet

Ce dépôt propose un **laboratoire de sécurité réseau local, conteneurisé et entièrement reproductible**. Il met en œuvre un pare-feu Linux rigoureux basé sur `iptables-nft` et le suivi d'état (`conntrack`), interfaçant deux zones réseau isolées via **Podman rootless**.

### Problématique opérationnelle
Dans une architecture multicouche, comment cloisonner des zones sensibles, appliquer le principe du **refus par défaut** (*default-deny*), autoriser strictement les flux métier indispensables (ex. HTTP sur port spécifique) et empêcher tout rebond ou connexion non sollicitée ?

### Objectifs Pédagogiques & Techniques
1. **Maîtrise de Netfilter :** Manipulation des tables et chaînes (`INPUT`, `OUTPUT`, `FORWARD`) ainsi que des états de connexion (`ESTABLISHED`, `RELATED`, `INVALID`).
2. **Segmentation Réseau :** Création de sous-réseaux isolés sans publication de ports sur l'hôte, garantissant qu'aucun trafic ne transite sans l'aval du pare-feu central.
3. **Audit & Durcissement :** Comparaison méthodique entre une politique permissive (baseline) et une politique de sécurité durcie (hardened).
4. **Traçabilité & Preuves :** Génération automatique de rapports d'exécution horodatés et conformes aux exigences académiques.

---

## 📐 2. Architecture et Topologie

Le laboratoire déploie trois conteneurs interconnectés via des réseaux internes Podman dédiés, isolant complètement le trafic de test de l'hôte physique.

```mermaid
graph TB
    subgraph Host ["Hôte Linux — Environnement Podman Rootless"]
        direction TB
        
        subgraph NetClient ["Zone Client (10.77.10.0/24)"]
            Client["<b>fwlab-client</b><br/>IP: 10.77.10.10<br/>Outils: curl, nmap, ping"]
        end

        subgraph Firewall ["Routeur / Pare-feu Central"]
            FW["<b>fwlab-firewall</b><br/>Eth0: 10.77.10.254<br/>Eth1: 10.77.20.254<br/>Moteur: iptables-nft + conntrack"]
        end

        subgraph NetServer ["Zone Serveur (10.77.20.0/24)"]
            Server["<b>fwlab-server</b><br/>IP: 10.77.20.10<br/>Services: HTTP :8080 & :9090"]
        end

        Client <-->|"Routage Statique<br/>Interface Interne 1"| FW
        FW -->|"Filtrage Stateful<br/>Interface Interne 2"| Server
    end

    style Host fill:#f8fafc,stroke:#cbd5e1,stroke-width:2px
    style NetClient fill:#eff6ff,stroke:#3b82f6,stroke-width:2px
    style Firewall fill:#fef3c7,stroke:#f59e0b,stroke-width:2px
    style NetServer fill:#f0fdf4,stroke:#22c55e,stroke-width:2px
    style Client fill:#ffffff,stroke:#1d4ed8,stroke-width:1px
    style FW fill:#ffffff,stroke:#b45309,stroke-width:2px
    style Server fill:#ffffff,stroke:#15803d,stroke-width:1px
```

### Spécifications des Composants

| Composant | Rôle Principal | Adresse IPv4 | Interfaces Réseau |
| :--- | :--- | :--- | :--- |
| **`fwlab-client`** | Génération des flux de test et sondes d'audit | `10.77.10.10/24` | Connecté uniquement au réseau client |
| **`fwlab-firewall`** | Routage inter-vlan, filtrage stateful et comptage | `10.77.10.254` / `10.77.20.254` | Connecté aux deux réseaux (Bridge central) |
| **`fwlab-server`** | Hébergement des services applicatifs et web | `10.77.20.10/24` | Connecté uniquement au réseau serveur |

---

## 🔒 3. Matrice de Filtrage et Politique de Sécurité

Le tableau ci-dessous synthétise la transition entre la configuration initiale permissive (*Baseline*) et la configuration de référence durcie (*Hardened*).

| Flux Réseau / Cas d'Usage | Protocole / Port | Politique Baseline | Politique Durcie (Secure) | Justification Technique & État |
| :--- | :--- | :--- | :--- | :--- |
| **Politique Globale FORWARD** | Tout trafic | `ACCEPT` | **`DROP`** | Application stricte du principe du refus par défaut. |
| **Connexions Invalides** | Tout paquet | `ACCEPT` | **`DROP`** | Stoppe immédiatement les paquets corrompus ou hors-contexte. |
| **Trafic Établi / Relatif** | `ESTABLISHED, RELATED` | `ACCEPT` | **`ACCEPT`** | Permet les retours de flux légitimes sans rouvrir les ports. |
| **Client → Serveur Web Métier** | TCP `8080` | `ACCEPT` | **`ACCEPT`** | Autorise l'accès au service applicatif autorisé. |
| **Client → Serveur Web Secondaire** | TCP `9090` | `ACCEPT` | **`DROP` (Filtré)** | Bloque l'accès aux services non autorisés ou administratifs. |
| **Diagnostics Réseau (Ping)** | ICMP (Echo Request) | `ACCEPT` | **`ACCEPT`** | Limité aux types explicites nécessaires au diagnostic. |
| **Connexion Inverse (Serveur → Client)**| TCP (Syn non sollicité)| `ACCEPT` | **`DROP`** | Empêche un attaquant de rebondir depuis le serveur vers le client. |

### Diagramme de Décision du Paquet (`FORWARD`)

```mermaid
flowchart TD
    Start([Paquet entre dans FORWARD]) --> StateCheck{État conntrack ?}
    
    StateCheck -->|INVALID| Drop1[❌ DROP + Incrément Compteur]
    StateCheck -->|ESTABLISHED / RELATED| Accept1[✅ ACCEPT Flux établi]
    StateCheck -->|NEW / Autres| RuleCheck{Règle métier validée ?}
    
    RuleCheck -->|TCP 8080 ou ICMP autorisé| Accept2[✅ ACCEPT Connexion permise]
    RuleCheck -->|TCP 9090 ou autre port| Drop2[❌ DROP / REJECT Paquet non autorisé]

    style Start fill:#e2e8f0,stroke:#475569,stroke-width:2px
    style StateCheck fill:#fef9c3,stroke:#ca8a04,stroke-width:2px
    style RuleCheck fill:#fef9c3,stroke:#ca8a04,stroke-width:2px
    style Drop1 fill:#fee2e2,stroke:#dc2626,stroke-width:2px
    style Drop2 fill:#fee2e2,stroke:#dc2626,stroke-width:2px
    style Accept1 fill:#dcfce7,stroke:#16a34a,stroke-width:2px
    style Accept2 fill:#dcfce7,stroke:#16a34a,stroke-width:2px
```

---

## 🚀 4. Démarrage Rapide et Automatisation

### Prérequis Système
- Système Linux compatible (ex. Fedora, Bazzite, RHEL ou Ubuntu avec backend Netavark).
- **Podman** (en mode rootless, vérifié par `podman info --format '{{.Host.Security.Rootless}}'`).
- **GNU Make** et **Bash**.

### Commandes Disponibles via le Makefile

Le projet est entièrement piloté par un `Makefile` unifié :

```bash
make setup      # 1. Crée les réseaux Podman et déploie les conteneurs
make baseline   # 2. Applique la politique de référence permissive
make test       # 3. Exécute la suite de tests et journalise les preuves
make harden     # 4. Applique la politique de pare-feu durcie
make test       # 5. Ré-exécute les tests pour valider le blocage
make report     # 6. Génère le rapport académique PDF complet (ReportLab)
make all        # Exécute l'intégralité de la chaîne (setup -> harden -> test -> report)
make cleanup    # Nettoie l'ensemble des conteneurs et réseaux du lab
```

---

## 📊 5. Validation et Scénarios de Test

Les tests fonctionnels comparent systématiquement le comportement avant et après application du durcissement.

| ID Scénario | Intitulé du Test | Attendu en Baseline | Attendu en Mode Durci | Statut Observé |
| :--- | :--- | :--- | :--- | :--- |
| **T01** | Accès HTTP Port `8080` | `HTTP 200 OK` | `HTTP 200 OK` | ✅ **PASS** |
| **T02** | Accès HTTP Port `9090` | `HTTP 200 OK` | `Timeout / Filtré` | ✅ **PASS** |
| **T03** | Test de connectivité Ping | `0% packet loss` | `0% packet loss` | ✅ **PASS** |
| **T04** | Connexion initiée du Serveur vers Client | Établie | Bloquée | ✅ **PASS** |
| **T05** | Audit Nmap des ports `8080` & `9090` | Les deux ouverts | `8080` ouvert, `9090` filtré | ✅ **PASS** |

---

## 🏛️ 6. Référentiels de Sécurité & Conformité

Le laboratoire s'aligne sur les standards internationaux de sécurité pour structurer sa démarche de défense en profondeur :

| Référentiel | Exigence / Recommandation | Implémentation dans le Lab |
| :--- | :--- | :--- |
| **NIST SP 800-41 Rev. 1** | Politiques de filtrage stateful et refus par défaut | Utilisation de `conntrack` et règle finale `DROP` sur `FORWARD`. |
| **NIST SP 800-190** | Sécurité des conteneurs & séparation des privilèges | Utilisation exclusive de Podman rootless, isolation des namespaces réseau. |
| **CIS Controls v8.1 (Ctrl 4)** | Maintenance et configuration sécurisée des actifs | Documentation rigoureuse des règles de pare-feu et traçabilité. |
| **CIS Controls v8.1 (Ctrl 12)** | Défense et segmentation de l'architecture réseau | Cloisonnement strict en deux VLANs virtuels interconnectés par routeur filtrant. |

---

## 📁 7. Structure du Dépôt

```text
iptables-security-lab/
├── README.md               # Documentation technique détaillée
├── Makefile                # Automatisation globale du laboratoire
├── containers/
│   ├── client.Containerfile # Image du client de test (curl, nmap, iputils)
│   ├── firewall.Containerfile# Image du pare-feu (iptables, conntrack, iproute2)
│   ├── server.Containerfile # Image du serveur applicatif
│   └── server.py           # Script HTTP multi-port (8080 & 9090)
├── firewall/
│   ├── baseline.rules      # Règles permissives de référence
│   └── secure.rules        # Règles de durcissement (Refus par défaut)
├── scripts/
│   ├── setup.sh            # Déploiement des réseaux et conteneurs Podman
│   ├── test.sh             # Exécution des sondes et collecte des preuves
│   └── cleanup.sh          # Nettoyage des ressources du laboratoire
├── evidence/               # Journaux de preuves horodatés (générés)
│   ├── before.txt          # Résultats en mode baseline
│   ├── after.txt           # Résultats en mode durci
│   └── firewall-rules.txt  # État des tables iptables et compteurs
└── docs/
    └── rapport.pdf         # Rapport académique complet généré sous ReportLab
```

---

<div align="center">

**Network Security Lab · Academic Project**  
*Secure by design — Test before trust — Evidence over assumptions*

</div>
