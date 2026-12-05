# Architecture du Laboratoire — iptables-security-lab

## 1. Topologie Réseau

Le laboratoire met en place une architecture cloisonnée à trois conteneurs connectés par l'intermédiaire de deux réseaux virtuels Podman internes (`net-client` et `net-server`). Aucun accès direct aux réseaux externes n'est requis ; le filtrage est assuré par un nœud pare-feu central (`firewall`).

```
                                  [ Réseau Client ]
                                  Subnet: 192.168.10.0/24
                                  Gateway: 192.168.10.1
                                         │
                                   ┌─────┴─────┐
                                   │  Client   │ IP: 192.168.10.10
                                   └─────┬─────┘
                                         │ eth0 (192.168.10.2)
                                   ┌─────┴─────┐
                                   │ Firewall  │ (Conteneur Pare-feu / Routeur)
                                   └─────┬─────┘
                                         │ eth1 (192.168.20.2)
                                   ┌─────┴─────┐
                                   │  Server   │ IP: 192.168.20.10
                                   └─────┬─────┘
                                         │
                                  [ Réseau Serveur ]
                                  Subnet: 192.168.20.0/24
                                  Gateway: 192.168.20.1
```

## 2. Spécification des Composants

| Composant | Image Base | Rôle / Fonction | Adressage IP | Capacités / Sécurité |
| --- | --- | --- | --- | --- |
| **Client** | `alpine:3.21` | Poste client générant du trafic test (`curl`, `nmap`, `ping`) | `192.168.10.10` | `NET_RAW`, `NET_ADMIN` |
| **Firewall** | `alpine:3.21` | Routeur et pare-feu stateful (`iptables`, `conntrack`) | Client: `192.168.10.2`<br>Server: `192.168.20.2` | `NET_ADMIN`, `net.ipv4.ip_forward=1` |
| **Server** | `alpine:3.21` | Serveur HTTP hébergeant deux services (ports 8080 et 9090) | `192.168.20.10` | `NET_RAW`, `NET_ADMIN` |

## 3. Flux Réseau et Routage
- Le client route l'ensemble de son trafic non local vers la passerelle `192.168.10.2` (interface eth0 du Firewall).
- Le serveur route son trafic de retour vers la passerelle `192.168.20.2` (interface eth1 du Firewall).
- Le noyau du Firewall active l'option `net.ipv4.ip_forward=1`, permettant le transfert des paquets IP entre les interfaces `eth0` et `eth1` sous le contrôle des chaînes `FORWARD` d'`iptables`.
