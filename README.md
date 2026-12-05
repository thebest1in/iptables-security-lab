# TP — Sécurisation d'un Réseau de Conteneurs avec iptables et Podman

Laboratoire de sécurité réseau académique démontrant le filtrage paquets stateful, la segmentation réseau et le durcissement de pare-feu conformément aux recommandations **NIST SP 800-41 Rev.1**, **NIST SP 800-190** et **CIS Controls v8.1**.

## 🏗️ Architecture du Laboratoire

Le laboratoire met en œuvre 3 conteneurs isolés via deux réseaux internes Podman distincts, tout le trafic inter-réseau transitant obligatoirement par un conteneur pare-feu dédié doté de la capacité `NET_ADMIN`.

```
                  [ Réseau Client ] (192.168.10.0/24)
                           │
                     ┌─────┴─────┐
                     │  Client   │ (192.168.10.10) - Privilèges: NET_RAW
                     └─────┬─────┘
                           │ (eth0: 192.168.10.2)
                     ┌─────┴─────┐
                     │ Firewall  │ (Conteneur Passerelle / Filtrage iptables) - Privilèges: NET_ADMIN
                     └─────┬─────┘
                           │ (eth1: 192.168.20.2)
                     ┌─────┴─────┐
                     │  Server   │ (192.168.20.10) - Privilèges: NET_RAW
                     └─────┬─────┘
                           │
                  [ Réseau Serveur ] (192.168.20.0/24)
```

- **Client (`192.168.10.10`)** : Conteneur simulant un poste utilisateur (outils : `curl`, `nmap`, `ping`, `tcpdump`).
- **Firewall (`192.168.10.2` / `192.168.20.2`)** : Conteneur routeur/pare-feu exécutant `iptables`, `ip6tables`, `conntrack` et le routage IPv4 (`ip_forward`).
- **Server (`192.168.20.10`)** : Conteneur hébergeant deux services HTTP de test sur les ports **8080** (autorisé) et **9090** (bloqué).

---

## 🚀 Guide d'Utilisation rapide (Makefile)

Le projet dispose d'un `Makefile` automatisant l'ensemble du cycle de vie du TP selon l'ordre strict requis :

| Commande | Description |
| --- | --- |
| `make setup` | Crée les réseaux Podman, construit les images et démarre les conteneurs. |
| `make baseline` | Applique les règles de pare-feu permissives (Baseline). |
| `make test` | Exécute la suite de tests baseline et hardened, collecte les preuves et compteurs. |
| `make report` | Génère le rapport académique PDF dans `docs/rapport.pdf`. |
| `make all` | Exécute l'intégralité du pipeline (`setup` → `baseline` → `test` → `report`). |
| `make cleanup` | Arrête et supprime les conteneurs et réseaux. |

---

## 🔒 Politique de Sécurité & Référentiels

- **Default Deny** : Rejet par défaut de tout trafic non explicitement autorisé sur `INPUT` et `FORWARD` (NIST SP 800-41).
- **Stateful Inspection** : Suivi des états de connexion (`ESTABLISHED`, `RELATED`) via Netfilter `conntrack`.
- **IPv6 Hardening** : Désactivation explicite du trafic IPv6 via `ip6tables DROP` pour empêcher tout contournement.
- **Moindre Privilège** : Utilisation de Podman rootless, conteneurs non privilégiés hormis `NET_ADMIN` pour le pare-feu et `NET_RAW` pour les diagnostics réseau (NIST SP 800-190).
- **Segmentation Réseau** : Séparation stricte en deux réseaux internes (CIS Control 12).
- **Journalisation & Compteurs** : Règle de journalisation limitée (`--limit 5/min`) et vérification par compteurs `iptables` (CIS Control 13). 
  *Remarque technique :* Les messages `LOG` d'iptables étant émis par le noyau Linux hôte/conteneur dans le tampon du noyau (`dmesg` / `/dev/kmsg`), ils n'apparaissent pas directement dans les flux stdout/stderr des conteneurs Podman ; la traçabilité est validée via l'incrémentation des compteurs `iptables -L -v -n`.

---

## 📂 Structure du Projet

```
iptables-security-lab/
├── README.md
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
│   └── after.txt
└── docs/
    └── rapport.pdf
```
