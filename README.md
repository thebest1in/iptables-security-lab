# TP — Sécurisation d'un Réseau de Conteneurs avec iptables et Podman

Laboratoire de sécurité réseau académique démontrant le filtrage paquets stateful, la segmentation réseau et le durcissement de pare-feu conformément aux recommandations **NIST SP 800-41 Rev.1**, **NIST SP 800-190** et **CIS Controls v8.1**.

## 🏗️ Architecture du Laboratoire

Le laboratoire met en œuvre 3 conteneurs isolés via deux réseaux internes Podman distincts, tout le trafic inter-réseau transitant obligatoirement par un conteneur pare-feu dédié doté de la capacité `NET_ADMIN`.

```
                  [ Réseau Client ] (192.168.10.0/24)
                           │
                     ┌─────┴─────┐
                     │  Client   │ (192.168.10.10)
                     └─────┬─────┘
                           │ (eth0: 192.168.10.2)
                     ┌─────┴─────┐
                     │ Firewall  │ (Conteneur Passerelle / Filtrage iptables)
                     └─────┬─────┘
                           │ (eth1: 192.168.20.2)
                     ┌─────┴─────┐
                     │  Server   │ (192.168.20.10)
                     └─────┬─────┘
                           │
                  [ Réseau Serveur ] (192.168.20.0/24)
```

- **Client (`192.168.10.10`)** : Conteneur simulant un poste utilisateur (outils : `curl`, `nmap`, `ping`, `tcpdump`).
- **Firewall (`192.168.10.2` / `192.168.20.2`)** : Conteneur routeur/pare-feu exécutant `iptables`, `conntrack` et le routage IPv4 (`ip_forward`).
- **Server (`192.168.20.10`)** : Conteneur hébergeant deux services HTTP de test sur les ports **8080** (autorisé) et **9090** (bloqué).

---

## 🚀 Guide d'Utilisation rapide (Makefile)

Le projet dispose d'un `Makefile` automatisant l'ensemble du cycle de vie du TP :

| Commande | Description |
| --- | --- |
| `make setup` | Crée les réseaux Podman, construit les images et démarre les conteneurs. |
| `make baseline` | Applique les règles de pare-feu permissives (Baseline). |
| `make harden` | Applique la politique de sécurité stricte (Default DROP, State, ports filtrés). |
| `make test` | Exécute la suite de tests (ping, curl 8080/9090, nmap) et archive les preuves. |
| `make logs` | Affiche les logs et les compteurs de règles iptables. |
| `make cleanup` | Arrête et supprime les conteneurs et réseaux. |

---

## 🔒 Politique de Sécurité & Référentiels

- **Default DROP** : Rejet par défaut de tout trafic non explicitement autorisé (NIST SP 800-41).
- **Stateful Inspection** : Suivi des états de connexion (`ESTABLISHED`, `RELATED`) via Netfilter `conntrack`.
- **Moindre Privilège** : Utilisation de Podman rootless et conteneurs non privilégiés hormis `NET_ADMIN` pour le pare-feu (NIST SP 800-190).
- **Segmentation Réseau** : Séparation stricte en deux réseaux internes (CIS Control 12).
- **Traçabilité** : Compteurs et journalisation (CIS Control 13).

---

## 📂 Structure du Projet

```
iptables-security-lab/
├── README.md
├── AGENTS.md
├── Makefile
├── containers/
│   ├── client.Containerfile
│   ├── firewall.Containerfile
│   └── server.Containerfile
├── firewall/
│   ├── baseline.rules
│   └── secure.rules
├── scripts/
│   ├── setup.sh
│   ├── test.sh
│   └── cleanup.sh
├── evidence/
│   ├── before.txt
│   ├── after.txt
│   └── firewall-rules.txt
└── docs/
    ├── architecture.md
    ├── security-controls.md
    └── rapport.pdf
```
