<div align="center">

# IPTABLES SECURITY LAB

**Segmentation réseau · Filtrage stateful · Durcissement Linux**

![Podman](https://img.shields.io/badge/Podman-Rootless-892CA0?logo=podman&logoColor=white)
![Linux](https://img.shields.io/badge/Linux-Netfilter-FCC624?logo=linux&logoColor=black)
![iptables](https://img.shields.io/badge/Firewall-iptables-243B53)
![Bash](https://img.shields.io/badge/Automation-Bash-4EAA25?logo=gnubash&logoColor=white)
![NIST](https://img.shields.io/badge/Security-NIST%20%7C%20CIS-2563EB)

*Travaux pratiques — Sécurité des réseaux et mobile*  
Cycle ingénieur · Cyber Security & Cloud Computing

[Architecture](#architecture) · [Politique de sécurité](#politique-de-sécurité) · [Exécution](#exécution) · [Validation](#validation) · [Référentiels](#référentiels-de-sécurité)

</div>

> **Statut : implémentation et tests annoncés comme terminés.** Les cinq scénarios fonctionnels ci-dessous reprennent les résultats communiqués par l’agent. Les fichiers de preuve et le code du dépôt n’ont pas été inspectés indépendamment lors de cette mise à jour.

## Présentation

Ce projet propose un laboratoire local et reproductible pour étudier le filtrage réseau avec **iptables**, le mécanisme de suivi des connexions **conntrack** et la segmentation réseau à l'aide de **Podman rootless**.

La problématique est la suivante : comment autoriser uniquement les flux réseau nécessaires entre deux zones tout en bloquant les connexions non autorisées et en préservant les échanges légitimes ?

Le TP compare deux configurations d'un même pare-feu : une configuration de référence permissive pour les flux de test, puis une configuration durcie reposant sur une politique de refus par défaut. Chaque résultat doit être justifié par une observation réelle.

### Objectifs pédagogiques

- Comprendre le rôle de Netfilter et des chaînes `INPUT`, `OUTPUT` et `FORWARD`.
- Construire deux segments réseau isolés reliés par un pare-feu Linux.
- Appliquer des règles de filtrage stateful et le principe du refus par défaut.
- Comparer les flux autorisés et bloqués à l'aide de tests et de captures réseau.
- Relier le plan d’adressage et les mesures mises en œuvre à des recommandations NIST et CIS applicables.

## Architecture

```mermaid
flowchart LR
    subgraph HOST["Hôte Linux — Podman rootless"]
        direction LR
        subgraph NET1["Zone client · 10.77.10.0/24"]
            C["Client Linux<br/>10.77.10.10<br/>curl · Nmap · ping"]
        end
        F["Pare-feu Linux<br/>10.77.10.254 / 10.77.20.254<br/>iptables · conntrack"]
        subgraph NET2["Zone serveur · 10.77.20.0/24"]
            S["Serveur HTTP<br/>10.77.20.10<br/>TCP 8080 / TCP 9090"]
        end
        C <-->|"Routage statique"| F
        F -->|"TCP 8080 : autorisé"| S
        F -.->|"TCP 9090 : bloqué après durcissement"| S
        S -.->|"Nouvelle connexion inverse : bloquée"| F
    end
    classDef firewall fill:#fef3c7,stroke:#b45309,color:#78350f
    classDef endpoint fill:#eff6ff,stroke:#2563eb,color:#1e3a8a
    class F firewall
    class C,S endpoint
```

| Composant | Adressage IPv4 | Fonction |
|---|---|---|
| `fwlab-client` | `10.77.10.10/24` | Génération et validation des flux |
| `fwlab-firewall` | `10.77.10.254/24` et `10.77.20.254/24` | Routage, filtrage et compteurs |
| `fwlab-server` | `10.77.20.10/24` | Services HTTP sur 8080 et 9090 |

Les deux réseaux Podman sont internes. Le client et le serveur appartiennent chacun à un seul réseau ; seul le pare-feu est connecté aux deux. Les routes vers le segment distant passent par le pare-feu. Aucun port n'est publié sur l'hôte.

Le plan d’adressage reprend la conception initiale ; les adresses effectives et les noms des conteneurs ne sont pas confirmés par le résumé de l’agent. Vérifier `scripts/setup.sh` et `podman network inspect` avant la démonstration. La topologie représente le chemin attendu, dont l'absence de contournement doit être testée.

## Stack technique

| Technologie | Rôle |
|---|---|
| Podman rootless / Netavark | Conteneurs et réseaux internes |
| Linux / iptables-nft / conntrack | Routage et filtrage stateful |
| Python | Serveur HTTP de démonstration sur les ports 8080 et 9090 |
| Bash / GNU Make | Automatisation du TP |
| ReportLab | Génération du rapport académique PDF |
| curl / Nmap / ping | Tests de connectivité et d'accès |
| tcpdump | Captures réseau, si autorisé par l'environnement |

## Politique de sécurité

La politique ci-dessous décrit les exigences de conception. Vérifier leur application exacte dans `firewall/secure.rules` et `evidence/firewall-rules.txt`.

Le filtrage inter-réseaux relève principalement de la chaîne `FORWARD`. Les chaînes `INPUT` et `OUTPUT` protègent les communications propres au conteneur pare-feu.

| Flux ou état | Action en mode durci |
|---|---|
| Politiques par défaut INPUT, FORWARD, OUTPUT | DROP |
| Interface loopback du pare-feu | ACCEPT |
| Connexions INVALID | DROP |
| Connexions ESTABLISHED, RELATED | ACCEPT |
| Client → serveur TCP/8080 | ACCEPT |
| Client → serveur TCP/9090 | DROP |
| ICMP de diagnostic client → serveur | ACCEPT, types explicitement définis |
| Nouvelle connexion serveur → client | DROP |
| Autres flux | DROP |

Les autorisations doivent être limitées aux interfaces, adresses et états attendus. Les règles de journalisation, si disponibles, doivent être limitées en débit. Les compteurs de paquets et d'octets restent la preuve minimale du filtrage. L'IPv6 doit être traité explicitement ou désactivé uniquement dans les espaces réseau du laboratoire.

```mermaid
flowchart TD
    A["Paquet entrant dans FORWARD"] --> B{"État INVALID ?"}
    B -->|Oui| D["DROP + compteur"]
    B -->|Non| E{"ESTABLISHED / RELATED ?"}
    E -->|Oui| P["ACCEPT"]
    E -->|Non| F{"Flux client autorisé ?"}
    F -->|"TCP 8080 ou ICMP prévu"| P
    F -->|Non| D
```

### Contraintes de sécurité

- Toutes les commandes iptables et les modifications de routage s'exécutent exclusivement dans les espaces réseau du laboratoire.
- Pas de `sudo podman`, de mode `--privileged`, de réseau hôte ni de montage du socket Podman. Ne pas modifier le pare-feu, les routes ou les services de l'hôte.
- Conserver SELinux et seccomp actifs. Réduire les capacités ; réserver `NET_ADMIN` au pare-feu et n'accorder `NET_RAW` qu'aux composants qui en ont besoin pour les diagnostics.
- Utiliser des réseaux internes et des images de base identifiées par version ou digest ; aucun trafic de test vers des systèmes externes.
- En cas d'incompatibilité rootless, arrêter le déploiement et documenter la cause. Ne pas contourner les restrictions par une élévation de privilèges.

## Structure du dépôt

```text
iptables-security-lab/
├── README.md
├── Makefile
├── containers/
│   ├── client.Containerfile
│   ├── firewall.Containerfile
│   ├── server.Containerfile
│   └── server.py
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

Les fichiers ci-dessus correspondent à la structure communiquée par l’agent. Leur contenu reste à vérifier dans le dépôt local.

## Exécution

### Prérequis

Hôte Linux (Bazzite ou distribution compatible), Podman rootless avec Netavark, Bash, GNU Make, accès aux images de base lors de la construction et prise en charge de Netfilter/conntrack dans les espaces de noms. Aucun accès Internet n'est nécessaire au trafic de démonstration après construction des images.

```bash
podman --version
podman info --format '{{.Host.Security.Rootless}}'
podman info --format '{{.Host.NetworkBackend}}'
```

La seconde commande doit renvoyer `true`. Vérifier également la disponibilité de `NET_ADMIN`, du routage et d’iptables dans le laboratoire.

### Déploiement et démonstration

Les cibles Makefile communiquées par l’agent sont les suivantes :

```bash
make all         # Exécuter le scénario complet et générer le rapport PDF
make setup       # Créer l'environnement Podman
make baseline    # Appliquer la politique initiale
make harden      # Appliquer les règles sécurisées
make test        # Exécuter les tests et collecter les preuves
make report      # Générer le rapport académique PDF
make cleanup     # Supprimer les ressources du laboratoire
```

Pour une démonstration manuelle, exécuter `make setup`, `make baseline`, `make test`, `make harden`, `make test`, puis `make report`. Consulter les fichiers de preuve avant le nettoyage. Vérifier le comportement exact des cibles dans le Makefile local, notamment la conservation des preuves des deux phases.

## Validation

### Résultats communiqués

| ID | Scénario | Baseline | Hardened | Statut annoncé |
|---|---|---|---|---|
| T01 | HTTP TCP/8080 | HTTP 200 OK | HTTP 200 OK | PASS |
| T02 | HTTP TCP/9090 | HTTP 200 OK | Timeout / bloqué | PASS |
| T03 | Ping ICMP | Autorisé | Autorisé | PASS |
| T04 | Nouvelle connexion serveur → client | Autorisée | Bloquée | PASS |
| T05 | Scan Nmap TCP/8080 et TCP/9090 | Deux ports ouverts | 8080 ouvert, 9090 filtré | PASS |

**Bilan fonctionnel annoncé : 5/5 scénarios réussis.** Ces résultats sont rapportés par l’agent et non vérifiés directement dans les journaux. Le retour HTTP 200 montre que les échanges autorisés aboutissent ; il ne constitue pas à lui seul une preuve indépendante de l’état conntrack.

### Contrôles complémentaires à vérifier

| Contrôle | Statut dans les informations reçues |
|---|---|
| Absence de chemin contournant le firewall (test avec forwarding désactivé) | Non documenté |
| Capacités effectives des conteneurs et mode rootless | Non documenté |
| Compteurs DROP correspondant aux connexions bloquées | Fichier annoncé ; contenu à vérifier |
| Listener client opérationnel pour le test inverse | Non documenté |
| Gestion IPv6 et capture réseau | Non documenté |

### Commandes d'observation

Exemples de commandes d’observation, avec les noms et adresses de la topologie cible ; adapter ces valeurs à celles définies dans `scripts/setup.sh` :

```bash
# Vérifier les services HTTP depuis le client
podman exec fwlab-client curl -fsS --connect-timeout 3 --max-time 5 http://10.77.20.10:8080/
podman exec fwlab-client curl -fsS --connect-timeout 3 --max-time 5 http://10.77.20.10:9090/

# Comparer l'état des deux ports (scan TCP connect)
podman exec fwlab-client nmap -sT -Pn -n -p 8080,9090 10.77.20.10

# Vérifier les règles et les compteurs
podman exec fwlab-firewall iptables -S
podman exec fwlab-firewall iptables -L FORWARD -n -v -x --line-numbers

# Vérifier le routage côté client
podman exec fwlab-client ip route
```

Un timeout seul ne prouve pas qu'un paquet a été bloqué par le firewall. Il doit être corroboré par le bon fonctionnement initial du service, les règles, les compteurs et, si disponible, la capture réseau.

### Éléments de preuve

| Élément | Contenu |
|---|---|
| `before.txt` | Résultats réels en mode baseline |
| `after.txt` | Résultats réels en mode durci |
| `firewall-rules.txt` | Règles actives et compteurs observés |
| Capture PCAP (facultative) | Non confirmée dans les livrables communiqués |
| `docs/rapport.pdf` | Méthodologie, résultats, analyse et limites |

Chaque test reçoit un statut `PASS`, `FAIL`, `ERROR` ou `NOT TESTED`. Les résultats doivent être horodatés et conservés sans modification artificielle. Une preuve non disponible doit être signalée, jamais inventée.

## Référentiels de sécurité

L'objectif est un alignement pédagogique et technique avec une sélection de recommandations applicables, et non une certification ou un audit complet.

| Référence | Mesure retenue | Vérification |
|---|---|---|
| NIST SP 800-41 Rev. 1 | Politique de refus par défaut et filtrage stateful | Règles actives, T01–T05 et vérification conntrack |
| NIST SP 800-190 | Réduction des privilèges et séparation des conteneurs | Inspection des capacités et de la topologie |
| CIS Controls v8.1 — Control 4 | Configuration sécurisée et documentée | Vérification des règles et paramètres |
| CIS Controls v8.1 — Control 12 | Architecture et segmentation réseau | Routes, réseaux internes et test de non-contournement |
| CIS Controls v8.1 — Control 13 | Surveillance et défense réseau | Compteurs et captures disponibles |

Ces correspondances décrivent les mesures visées et les vérifications nécessaires. Le rapport doit préciser, pour chaque mesure, son statut réel, les preuves collectées et les limites. Les CIS Controls ne sont pas des CIS Benchmarks ; aucun benchmark Docker n'est déclaré applicable automatiquement à Podman.

## Rapport académique

Le rapport `docs/rapport.pdf`, annoncé comme généré avec ReportLab, doit présenter le contexte, les concepts iptables/Netfilter, la topologie, le déroulement du TP, les résultats avant/après, la matrice NIST/CIS, les limites techniques et la bibliographie. Les captures d'écran doivent provenir de l'exécution réelle du laboratoire.

## Limites et périmètre

- La compatibilité de Podman rootless avec le routage et Netfilter dépend de la version du moteur, du backend réseau et du noyau. Les tests annoncés sont encourageants ; les paramètres effectifs de l’hôte restent à vérifier.
- Les conteneurs partagent le noyau de l'hôte et ne fournissent pas la même frontière d'isolation qu'une machine virtuelle.
- Le TP ne constitue ni un pare-feu de production ni une architecture Zero Trust complète ; il ne traite pas l'inspection applicative, la haute disponibilité ou la sécurité globale d'un SI.
- Pas de dashboard, de base de données, de pipeline CI/CD ou de plateforme de conformité : le périmètre reste celui d'un TP de sécurité réseau.

## Références officielles

- NIST, [SP 800-41 Rev. 1 — Guidelines on Firewalls and Firewall Policy](https://csrc.nist.gov/pubs/sp/800/41/r1/final), 2009.
- NIST, [SP 800-190 — Application Container Security Guide](https://csrc.nist.gov/pubs/sp/800/190/final), 2017.
- CIS, [Critical Security Controls v8.1](https://www.cisecurity.org/controls/v8-1), 2024 ; [liste des contrôles](https://www.cisecurity.org/controls/cis-controls-list).
- Podman, [Network create documentation](https://docs.podman.io/en/latest/markdown/podman-network-create.1.html) et [Network documentation](https://docs.podman.io/en/stable/markdown/podman-network.1.html).

---

<div align="center">

**Network Security Lab · Academic Project**  
*Secure by design — Test before trust — Evidence over assumptions*

</div>
