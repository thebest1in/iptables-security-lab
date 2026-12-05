# Référentiels de Sécurité & Contrôles — iptables-security-lab

Ce document établit la cartographie entre les configurations techniques du laboratoire et les recommandations des principaux référentiels de sécurité internationaux.

## 1. Matrice de Conformité et Références

| Référentiel | Contrôle / Exigence | Implémentation dans le TP |
| --- | --- | --- |
| **NIST SP 800-41 Rev.1** | Politique de filtrage et pare-feu (Firewall Guidelines) | Politique `Default DROP` sur les chaînes INPUT et FORWARD. Inspection d'état (`conntrack`). |
| **NIST SP 800-190** | Application Container Security Guide | Utilisation de Podman en mode rootless. Conteneurs non privilégiés hormis `NET_ADMIN` pour le pare-feu. Isolation des réseaux. |
| **CIS Controls v8.1** | **Control 4** : Secure Configuration | Configuration explicite, documentée et durcis des règles du pare-feu (`secure.rules`). |
| **CIS Controls v8.1** | **Control 12** : Network Infrastructure Management | Segmentation réseau stricte entre zone client et zone serveur via deux réseaux internes distincts. |
| **CIS Controls v8.1** | **Control 13** : Network Monitoring and Defense | Utilisation de compteurs `iptables`, journalisation (`--log-prefix`) et captures réseau (`tcpdump`). |

## 2. Analyse des Contrôles Clés

### A. Default Deny & Stateful Inspection (NIST SP 800-41)
La mise en place d'une politique par défaut `DROP` garantit qu'aucun flux non autorisé ne traverse le pare-feu. L'utilisation du module `conntrack` (`ESTABLISHED, RELATED`) permet d'autoriser le trafic retour des connexions légitimes tout en bloquant les tentatives d'intrusion ou les connexions non sollicitées initiées depuis la zone serveur.

### B. Moindre Privilège et Conteneurs (NIST SP 800-190)
L'utilisation de **Podman rootless** élimine le risque d'escalade de privilèges au niveau du système hôte. Chaque conteneur exécute uniquement les services strictement nécessaires, sans exposition inutile de ports sur l'hôte.

### C. Segmentation et Défense en Profondeur (CIS Controls 12 & 13)
L'isolation des réseaux empêche tout mouvement latéral direct entre les hôtes sans passer par les points de contrôle du pare-feu, où les flux sont inspectés, journalisés et filtrés.
