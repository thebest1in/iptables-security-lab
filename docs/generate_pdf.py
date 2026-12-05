import os
from reportlab.lib.pagesizes import A4
from reportlab.lib import colors
from reportlab.platypus import (
    SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, PageBreak, KeepTogether
)
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.pdfgen import canvas

class NumberedCanvas(canvas.Canvas):
    """
    Two-pass canvas to add running headers and footers with accurate total page count.
    """
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self._saved_page_states = []

    def showPage(self):
        self._saved_page_states.append(dict(self.__dict__))
        self._startPage()

    def save(self):
        num_pages = len(self._saved_page_states)
        for state in self._saved_page_states:
            self.__dict__.update(state)
            self.draw_header_footer(num_pages)
            super().showPage()
        super().save()

    def draw_header_footer(self, page_count):
        self.saveState()
        self.setFont("Helvetica", 9)
        self.setFillColor(colors.HexColor("#4A5568"))

        # Header (Only on pages after cover)
        if self._pageNumber > 1:
            self.drawString(54, 800, "TP Sécurité Réseau — iptables & Podman")
            self.setStrokeColor(colors.HexColor("#CBD5E0"))
            self.setLineWidth(0.5)
            self.line(54, 792, A4[0] - 54, 792)

        # Footer (On all pages)
        footer_text = f"Page {self._pageNumber} sur {page_count}"
        self.drawRightString(A4[0] - 54, 36, footer_text)
        self.drawString(54, 36, "Rapport Académique — Référentiels NIST SP 800-41 / CIS Controls")
        self.setStrokeColor(colors.HexColor("#CBD5E0"))
        self.setLineWidth(0.5)
        self.line(54, 48, A4[0] - 54, 48)

        self.restoreState()

def generate_pdf():
    pdf_path = "docs/rapport.pdf"
    os.makedirs(os.path.dirname(pdf_path), exist_ok=True)

    doc = SimpleDocTemplate(
        pdf_path,
        pagesize=A4,
        leftMargin=54,
        rightMargin=54,
        topMargin=72,
        bottomMargin=72
    )

    styles = getSampleStyleSheet()

    # Custom styles
    primary_color = colors.HexColor("#1A365D")
    secondary_color = colors.HexColor("#2B6CB0")
    text_color = colors.HexColor("#2D3748")

    title_style = ParagraphStyle(
        'CoverTitle',
        parent=styles['Normal'],
        fontName='Helvetica-Bold',
        fontSize=24,
        leading=30,
        textColor=primary_color,
        alignment=1, # Center
        spaceAfter=15
    )

    subtitle_style = ParagraphStyle(
        'CoverSubtitle',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=13,
        leading=18,
        textColor=secondary_color,
        alignment=1,
        spaceAfter=30
    )

    h1_style = ParagraphStyle(
        'Heading1_Custom',
        parent=styles['Heading1'],
        fontName='Helvetica-Bold',
        fontSize=16,
        leading=20,
        textColor=primary_color,
        spaceBefore=18,
        spaceAfter=8,
        keepWithNext=True
    )

    h2_style = ParagraphStyle(
        'Heading2_Custom',
        parent=styles['Heading2'],
        fontName='Helvetica-Bold',
        fontSize=12,
        leading=16,
        textColor=secondary_color,
        spaceBefore=12,
        spaceAfter=6,
        keepWithNext=True
    )

    body_style = ParagraphStyle(
        'Body_Custom',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=10,
        leading=14,
        textColor=text_color,
        spaceAfter=8
    )

    code_style = ParagraphStyle(
        'Code_Custom',
        parent=styles['Normal'],
        fontName='Courier',
        fontSize=8.5,
        leading=11,
        textColor=colors.HexColor("#1A202C"),
        spaceBefore=4,
        spaceAfter=4
    )

    story = []

    # ==================== PAGE DE GARDE ====================
    story.append(Spacer(1, 40))
    story.append(Paragraph("RAPPORT DE TRAVAUX PRATIQUES", subtitle_style))
    story.append(Paragraph("Sécurisation d'un Réseau de Conteneurs avec iptables et Podman", title_style))
    story.append(Spacer(1, 10))
    story.append(Paragraph("<b>Mise en œuvre d'un pare-feu stateful, segmentation réseau et alignement normative NIST & CIS</b>", ParagraphStyle('CoverDesc', parent=subtitle_style, fontSize=10, textColor=colors.HexColor("#718096"))))
    story.append(Spacer(1, 40))

    # Metadata Box
    meta_data = [
        [Paragraph("<b>Auteur :</b>", body_style), Paragraph("Étudiant en Sécurité Réseau & Systèmes", body_style)],
        [Paragraph("<b>Cadre :</b>", body_style), Paragraph("Laboratoire de Sécurité Réseau (TP iptables)", body_style)],
        [Paragraph("<b>Technologies :</b>", body_style), Paragraph("Podman Rootless, Linux Netfilter / iptables, Alpine Linux, Bash", body_style)],
        [Paragraph("<b>Référentiels :</b>", body_style), Paragraph("NIST SP 800-41 Rev.1, NIST SP 800-190, CIS Controls v8.1", body_style)],
        [Paragraph("<b>Date :</b>", body_style), Paragraph("Décembre 2026", body_style)]
    ]
    meta_table = Table(meta_data, colWidths=[110, 380])
    meta_table.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (-1,-1), colors.HexColor("#F7FAFC")),
        ('BOX', (0,0), (-1,-1), 1, colors.HexColor("#E2E8F0")),
        ('INNERGRID', (0,0), (-1,-1), 0.5, colors.HexColor("#EDF2F7")),
        ('TOPPADDING', (0,0), (-1,-1), 8),
        ('BOTTOMPADDING', (0,0), (-1,-1), 8),
        ('LEFTPADDING', (0,0), (-1,-1), 10),
        ('RIGHTPADDING', (0,0), (-1,-1), 10),
    ]))
    story.append(meta_table)
    story.append(Spacer(1, 40))

    # Sommaire / Abstract
    story.append(Paragraph("Résumé Exécutif", h2_style))
    story.append(Paragraph(
        "Ce rapport présente la conception, l'implémentation et la validation d'un laboratoire de sécurité réseau basé sur des conteneurs légers orchestrés par Podman en mode rootless. "
        "L'objectif principal est de démontrer le filtrage de paquets stateful à l'aide de Linux <b>netfilter / iptables</b>, la mise en œuvre de politiques de type <i>Default Deny</i>, "
        "la segmentation rigoureuse des flux inter-réseaux, ainsi que l'alignement des pratiques de sécurisation sur les référentiels reconnus (<b>NIST SP 800-41 Rev.1</b>, <b>NIST SP 800-190</b> et <b>CIS Controls v8.1</b>).",
        body_style
    ))
    story.append(PageBreak())

    # ==================== CHAPITRE 1 ====================
    story.append(Paragraph("1. Introduction et Objectifs", h1_style))
    story.append(Paragraph(
        "Dans les architectures conteneurisées modernes, la sécurité ne se limite pas à l'isolation des processus hôtes ; elle requiert un contrôle granulaire des flux réseau traversant "
        "les frontières logiques. Ce travail pratique vise à concevoir un environnement de simulation réseau contrôlé comprenant trois conteneurs isolés et un pare-feu central.",
        body_style
    ))
    story.append(Paragraph("Les objectifs pédagogiques et techniques de ce TP sont les suivants :", body_style))
    story.append(Paragraph("• Comprendre le fonctionnement de Netfilter et des tables/chaînes d'iptables sous Linux.", body_style))
    story.append(Paragraph("• Implémenter une politique de sécurité stricte basée sur le principe du refus par défaut (<i>Default Deny</i>).", body_style))
    story.append(Paragraph("• Mettre en œuvre l'inspection d'état (<i>stateful inspection</i>) avec le suivi des connexions (`conntrack`).", body_style))
    story.append(Paragraph("• Valider empiriquement l'efficacité du filtrage à l'aide d'outils de diagnostic (`ping`, `curl`, `nmap`, `tcpdump`).", body_style))
    story.append(Paragraph("• Structurer un rapport technique aligné sur les exigences normatives du NIST et du CIS.", body_style))

    # ==================== CHAPITRE 2 ====================
    story.append(Paragraph("2. Fondements Théoriques", h1_style))
    story.append(Paragraph(
        "Le sous-système <b>Netfilter</b> du noyau Linux fournit le cadre pour la manipulation et l'inspection des paquets réseau. "
        "<b>iptables</b> est l'outil d'espace utilisateur permettant de configurer les règles de filtrage au sein de tables spécialisées :",
        body_style
    ))
    story.append(Paragraph("• <b>Table `filter`</b> : Table principale dédiée au filtrage des paquets, comportant les chaînes `INPUT`, `FORWARD` et `OUTPUT`.", body_style))
    story.append(Paragraph("• <b>Table `nat`</b> : Utilisée pour la traduction d'adresses réseau (NAT), bien qu'en mode cloisonné interne le routage pur suffise.", body_style))
    story.append(Paragraph("• <b>Mécanisme `conntrack`</b> : Permet le suivi des états de connexion (`ESTABLISHED`, `RELATED`, `NEW`, `INVALID`), essentiel pour autoriser les flux de retour sans ouvrir de ports entrants superflus.", body_style))

    # ==================== CHAPITRE 3 ====================
    story.append(Paragraph("3. Architecture du Laboratoire", h1_style))
    story.append(Paragraph(
        "L'infrastructure repose sur 3 conteneurs Alpine Linux interconnectés par deux réseaux internes Podman pour garantir l'absence de routage implicite :",
        body_style
    ))

    arch_table_data = [
        [Paragraph("<b>Composant</b>", body_style), Paragraph("<b>Rôle</b>", body_style), Paragraph("<b>Adresse IP / Réseau</b>", body_style), Paragraph("<b>Sécurité</b>", body_style)],
        [Paragraph("Client", body_style), Paragraph("Génération de trafic (curl, nmap)", body_style), Paragraph("192.168.10.10<br/>(net-client)", body_style), Paragraph("Rootless, NET_RAW", body_style)],
        [Paragraph("Firewall", body_style), Paragraph("Passerelle & Filtrage iptables", body_style), Paragraph("eth0: 192.168.10.2<br/>eth1: 192.168.20.2", body_style), Paragraph("CAP_NET_ADMIN, ip_forward=1", body_style)],
        [Paragraph("Server", body_style), Paragraph("Services HTTP (8080 & 9090)", body_style), Paragraph("192.168.20.10<br/>(net-server)", body_style), Paragraph("Rootless, Double Listener", body_style)],
    ]
    t_arch = Table(arch_table_data, colWidths=[70, 150, 130, 154])
    t_arch.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (-1,0), colors.HexColor("#EDF2F7")),
        ('BOX', (0,0), (-1,-1), 1, colors.HexColor("#CBD5E0")),
        ('INNERGRID', (0,0), (-1,-1), 0.5, colors.HexColor("#E2E8F0")),
        ('TOPPADDING', (0,0), (-1,-1), 6),
        ('BOTTOMPADDING', (0,0), (-1,-1), 6),
        ('LEFTPADDING', (0,0), (-1,-1), 8),
        ('RIGHTPADDING', (0,0), (-1,-1), 8),
    ]))
    story.append(t_arch)
    story.append(Spacer(1, 10))

    # ==================== CHAPITRE 4 ====================
    story.append(Paragraph("4. Réalisation et Configuration", h1_style))
    story.append(Paragraph(
        "Le laboratoire est entièrement automatisé via un `Makefile` et des scripts Bash (`setup.sh`, `test.sh`, `cleanup.sh`). "
        "Les règles de pare-feu durcies appliquées dans `secure.rules` intègrent les principes fondamentaux du NIST SP 800-41 :",
        body_style
    ))
    story.append(Paragraph("Extrait des règles de filtrage (`secure.rules`) :", h2_style))

    rules_snippet = """# Politiques par defaut DROP
iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -P OUTPUT ACCEPT

# Acceptation des connexions etablies et reliees (Stateful)
iptables -A FORWARD -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

# Autoriser l'acces du client au serveur HTTP port 8080
iptables -A FORWARD -i eth0 -o eth1 -p tcp --dport 8080 -j ACCEPT

# Bloquer l'acces au port 9090 avec journalisation
iptables -A FORWARD -i eth0 -o eth1 -p tcp --dport 9090 -j LOG --log-prefix "BLOCKED-9090: "
iptables -A FORWARD -i eth0 -o eth1 -p tcp --dport 9090 -j DROP

# Bloquer les nouvelles connexions initiees du serveur vers le client
iptables -A FORWARD -i eth1 -o eth0 -m conntrack --ctstate NEW -j DROP"""

    story.append(Paragraph(rules_snippet.replace('\n', '<br/>').replace(' ', '&nbsp;'), code_style))
    story.append(Spacer(1, 10))

    # ==================== CHAPITRE 5 ====================
    story.append(Paragraph("5. Validation et Résultats", h1_style))
    story.append(Paragraph(
        "Les tests ont été exécutés avant et après l'application des règles de durcissement. Le tableau ci-dessous synthétise les observations empiriques collectées dans le dossier `evidence/` :",
        body_style
    ))

    val_table_data = [
        [Paragraph("<b>Test de Connectivité / Service</b>", body_style), Paragraph("<b>Avant (Baseline)</b>", body_style), Paragraph("<b>Après (Secure)</b>", body_style), Paragraph("<b>Statut</b>", body_style)],
        [Paragraph("Ping (ICMP Echo)", body_style), Paragraph("Autorisé", body_style), Paragraph("Autorisé", body_style), Paragraph("<font color='#276749'><b>Conforme</b></font>", body_style)],
        [Paragraph("HTTP Port 8080", body_style), Paragraph("Accessible", body_style), Paragraph("Accessible", body_style), Paragraph("<font color='#276749'><b>Conforme</b></font>", body_style)],
        [Paragraph("HTTP Port 9090", body_style), Paragraph("Accessible", body_style), Paragraph("<b>Bloqué (DROP)</b>", body_style), Paragraph("<font color='#276749'><b>Sécurisé</b></font>", body_style)],
        [Paragraph("Scan Nmap (8080, 9090)", body_style), Paragraph("Ouverts (2/2)", body_style), Paragraph("8080 ouvert, 9090 filtré", body_style), Paragraph("<font color='#276749'><b>Conforme</b></font>", body_style)],
        [Paragraph("Connexion Serveur → Client", body_style), Paragraph("Autorisée", body_style), Paragraph("<b>Bloquée (NEW DROP)</b>", body_style), Paragraph("<font color='#276749'><b>Sécurisé</b></font>", body_style)],
    ]
    t_val = Table(val_table_data, colWidths=[140, 100, 110, 154])
    t_val.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (-1,0), colors.HexColor("#EDF2F7")),
        ('BOX', (0,0), (-1,-1), 1, colors.HexColor("#CBD5E0")),
        ('INNERGRID', (0,0), (-1,-1), 0.5, colors.HexColor("#E2E8F0")),
        ('TOPPADDING', (0,0), (-1,-1), 6),
        ('BOTTOMPADDING', (0,0), (-1,-1), 6),
        ('LEFTPADDING', (0,0), (-1,-1), 8),
        ('RIGHTPADDING', (0,0), (-1,-1), 8),
    ]))
    story.append(t_val)
    story.append(Spacer(1, 15))

    # ==================== CHAPITRE 6 ====================
    story.append(Paragraph("6. Référentiels de Sécurité (NIST & CIS)", h1_style))
    story.append(Paragraph(
        "L'alignement normatif démontre la rigueur méthodologique du laboratoire par rapport aux standards industriels :",
        body_style
    ))
    story.append(Paragraph("• <b>NIST SP 800-41 Rev.1</b> : Respect de la politique <i>Default Deny</i> et mise en œuvre du filtrage stateful.", body_style))
    story.append(Paragraph("• <b>NIST SP 800-190</b> : Utilisation de Podman rootless, isolation par réseaux internes, limitation des privilèges au strict nécessaire (`NET_ADMIN` pour le pare-feu uniquement).", body_style))
    story.append(Paragraph("• <b>CIS Controls v8.1 (Control 4, 12, 13)</b> : Configuration sécurisée documentée, segmentation rigoureuse du réseau, et journalisation/surveillance via les compteurs `iptables`.", body_style))

    # ==================== CHAPITRE 7 ====================
    story.append(Paragraph("7. Limites et Perspectives", h1_style))
    story.append(Paragraph(
        "Bien que fonctionnel et robuste, ce laboratoire présente certaines limites inhérentes à sa portée pédagogique :",
        body_style
    ))
    story.append(Paragraph("• Absence de gestion centralisée des logs (SIEM / syslog distant).", body_style))
    story.append(Paragraph("• Filtrage limité aux couches 3 et 4 (pas d'inspection applicative approfondie de type WAF ou DPI).", body_style))
    story.append(Paragraph("• Perspectives d'amélioration : intégration de nftables natif, mise en place d'alertes en temps réel avec Falco ou Suricata.", body_style))

    # ==================== CHAPITRE 8 ====================
    story.append(Paragraph("8. Conclusion", h1_style))
    story.append(Paragraph(
        "Ce travail pratique a permis de concrétiser les concepts fondamentaux de la sécurité des réseaux conteneurisés. "
        "L'utilisation conjointe de Podman et d'iptables offre un environnement d'apprentissage puissant, reproductible et totalement sécurisé pour l'étude des pare-feux Linux.",
        body_style
    ))
    story.append(Spacer(1, 10))
    story.append(Paragraph("<b>Références Officielles :</b>", h2_style))
    story.append(Paragraph("1. NIST SP 800-41 Rev.1 — <i>Guidelines on Firewalls and Firewall Policy</i>.", body_style))
    story.append(Paragraph("2. NIST SP 800-190 — <i>Application Container Security Guide</i>.", body_style))
    story.append(Paragraph("3. CIS Controls v8.1 — <i>Controls 4, 12, and 13</i>.", body_style))

    doc.build(story, canvasmaker=NumberedCanvas)
    print(f"PDF report successfully generated at {pdf_path}")

if __name__ == "__main__":
    generate_pdf()
