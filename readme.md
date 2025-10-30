<div align="center">

# 🧹 Arch Janitor



*Outil complet de maintenance pour systèmes Arch Linux  Btrfs.*

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg?style=for-the-badge)](https://www.gnu.org/licenses/gpl-3.0)
[![Status](https://img.shields.io/badge/Status-En%20D%C3%A9veloppement-2ea44f?style=for-the-badge&logo=github)](https://github.com/sidix130/arch-janitor)
[![Version](https://img.shields.io/badge/Version-2.1.0-0052cc?style=for-the-badge&logo=git)](https://github.com/sidix130/arch-janitor/releases)

*<p>｡ ₊°༺ [Sidix130](https://github.com/sidix130) ༻°₊ ｡</p>*


[🚀 Installation](#-installation-rapide) • [📖 Documentation](#-utilisation) • [⚙️ Configuration](#-configuration) • [🤝 Contribution](#-contribution)

</div>
---

## 🎯 Pourquoi Arch Janitor ?

Arch Linux est un système "rolling release" qui nécessite une maintenance régulière. **Arch Janitor** automatise toutes les tâches fastidieuses tout en restant transparent et sécurisé.

```mermaid
graph LR
    %% === CHARTE GRAPHIQUE "ARCHON" ===
    classDef user fill:#1c2b3a,stroke:#58a6ff,stroke-width:3px,color:#FFFFFF;
    classDef module fill:#2d333b,stroke:#8b949e,stroke-width:2px,color:#FFFFFF;
    classDef output fill:#1f3027,stroke:#3fb950,stroke-width:2px,color:#FFFFFF;

    Start["🖥️<br/>sudo arch-janitor.sh<br/><small>--quick | --full | --auto</small>"]:::user
    
    Start --> M1["📦<br/><b>Paquets</b><br/><small>MàJ • Cache • Orphelins</small>"]:::module
    Start --> M2["💾<br/><b>Btrfs</b><br/><small>Balance • Scrub • Snapshots</small>"]:::module
    Start --> M3["⚙️<br/><b>Système</b><br/><small>Logs • Cache • Services</small>"]:::module
    Start --> M4["🛡️<br/><b>Sécurité</b><br/><small>Audit • SMART • SSH</small>"]:::module
    
    M1 & M2 & M3 & M4 --> Output["✅<br/><b>Rapport Final</b><br/><small>/var/log/system-maintenance.log</small>"]:::output
```

<div align="center">

**⚡ --quick**: 5 min • **🚀 --full**: 20 min • **🤖 --auto**: Compatible cron

</div>

---

### 📊 Exemple de sortie

```
╔═══════════════════════════════════════════════════════════════╗
║         MAINTENANCE SYSTÈME - ARCH LINUX + BTRFS              ║
║                     Version 2.1.0                             ║
╚═══════════════════════════════════════════════════════════════╝

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Vérifications préliminaires
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  ✓ Privilèges root OK
  ✓ Système de fichiers Btrfs détecté
  ✓ Charge CPU normale: 0.35
  ✓ Mémoire disponible: 9.3 GB
  ℹ Température CPU: 41.0°C

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  MODULE 1: GESTION DES PAQUETS
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

▶ Optimisation des miroirs
  ✓ Meilleurs miroirs sélectionnés (France, Allemagne)

▶ Mise à jour du système
  ✓ 35 paquet(s) mis à jour (372 MB téléchargés)

▶ Nettoyage du cache pacman
  ✓ Cache nettoyé (conservation des 3 dernières versions)

▶ Gestion des paquets orphelins
  ✓ 4 paquet(s) orphelin(s) supprimé(s)

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  RAPPORT DE MAINTENANCE COMPLET
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

▶ Actions Effectuées
  ✅ Paquets mis à jour: 35
  📸 Snapshots créés: 1
  ⌛ Durée d'exécution: 6m 23s
  ❌ Erreurs rencontrées: 0

▶ Recommandations
  ✓ Système en bon état - Aucune action urgente

╔═══════════════════════════════════════════════════════════════╗
║                  MAINTENANCE TERMINÉE                         ║
║                 Vérifiez le rapport ci-dessus                 ║
╚═══════════════════════════════════════════════════════════════╝
```

## ✨ Fonctionnalités

| Catégorie | Fonctionnalités |
|-----------|----------------|
| **🔄 Gestion des paquets** | • Mise à jour des paquets et des miroirs<br>• Nettoyage du cache des paquets<br>• Suppression des paquets orphelins<br>• Gestion des anciens noyaux |
| **💾 Gestion Btrfs** | • Équilibrage des systèmes de fichiers Btrfs<br>• Nettoyage et défragmentation<br>• Gestion avancée des snapshots<br>• Vérification d'intégrité avec scrub |
| **⚙️ Optimisation système** | • Nettoyage des fichiers temporaires<br>• Gestion des journaux système<br>• Optimisation SSD<br>• Nettoyage du cache utilisateur |
| **🔐 Sécurité** | • Vérification des mises à jour de sécurité<br>• Audit des permissions système<br>• Vérification de la sécurité SSH<br>• Analyse des journaux système |
| **📊 Rapports** | • Génération de rapports détaillés<br>• Métriques de performance<br>• Recommandations personnalisées<br>• Planification de la maintenance |

<style>
table {
    border-collapse: separate;
    border-spacing: 0;
    width: 100%;
    margin: 1.5em 0;
    border-radius: 8px;
    overflow: hidden;
    box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.1), 0 2px 4px -1px rgba(0, 0, 0, 0.06);
}

td, th {
    padding: 1rem;
    text-align: left;
    border: 1px solid #2d3748;
    background-color: #2d3748;
    color: #e2e8f0;
}

th {
    background-color: #1a202c;
    font-weight: 600;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    font-size: 0.75rem;
}

tr:nth-child(even) {
    background-color: #2d3748;
}

tr:hover {
    background-color: #4a5568;
}

/* Style pour les puces personnalisées */
li {
    list-style-type: none;
    position: relative;
    padding-left: 1.5em;
    margin-bottom: 0.5em;
}

li:before {
    content: "•";
    color: #4299e1;
    position: absolute;
    left: 0;
}
</style>

## 🚀 Installation

1. Clonez le dépôt :

   ```bash
   git clone https://github.com/votre-utilisateur/arch-janitor.git
   cd arch-janitor
   ```

2. Rendez le script exécutable :

   ```bash
   chmod +x arch-janitor.sh
   ```

3. Exécutez le script avec les droits administrateur :

   ```bash
   sudo ./arch-janitor.sh
   ```

## ⚙️ Configuration

### Fichier de configuration

Le script supporte deux niveaux de configuration :

1. **Système** : `/etc/system-maintenance.conf` (prioritaire)
2. **Utilisateur** : `~/.config/system-maintenance.conf`

### Options principales

```bash
# Taille maximale des journaux systemd
MAX_LOG_SIZE="100M"

# Vérifications réseau (pour mise à jour des miroirs)
ENABLE_NETWORK_CHECKS=true

# Seuil de balance Btrfs (en %)
BTRFS_BALANCE_THRESHOLD=80

# Intervalle de scrub Btrfs (en jours)
BTRFS_SCRUB_INTERVAL=30

# Nombre de noyaux à conserver
KEEP_LAST_KERNELS=2

# Âge maximum du cache (en jours)
CACHE_MAX_AGE_DAYS=30

# Activer l'audit de sécurité
ENABLE_SECURITY_AUDIT=true

# Vérifier les logs SSH
CHECK_SSH_LOGS=true

# Activer les notifications desktop
NOTIFICATION_ENABLED=true
```

### Exemple de configuration personnalisée

```bash
# Copier la configuration par défaut
sudo cp clean-sys.conf /etc/system-maintenance.conf

# Éditer selon vos besoins
sudo nano /etc/system-maintenance.conf
```

---

## 🛡️ Sécurité et bonnes pratiques

### Gestion des erreurs

Le script implémente :
- ✅ **Traps** pour gérer les interruptions (Ctrl+C)
- ✅ **Validation** de l'espace disque avant opérations
- ✅ **Vérification batterie** avant opérations lourdes Btrfs
- ✅ **Logs détaillés** dans `/var/log/system-maintenance.log`
- ✅ **Confirmations utilisateur** pour les actions destructives

### Recommandations

| ⚠️ Important | Description |
|--------------|-------------|
| **Snapshots** | Créez toujours un snapshot avant maintenance (`snapper` requis) |
| **Logs** | Consultez `/var/log/system-maintenance.log` en cas de problème |
| **Test** | Testez d'abord en mode `--quick` avant `--full` |
| **Backup** | Ayez une sauvegarde externe avant la première exécution |
| **Réseau** | Une connexion internet est requise pour les mises à jour |

---

## 📂 Structure du projet

```
arch-janitor/
├── arch-janitor.sh          # Script principal
├── clean-sys.conf           # Configuration exemple
├── cron/
│   └── auto-clean.sh           # Installateur systemd
├── docs/
│   ├── WORKFLOW.md          # Diagramme technique complet
│   └── CHANGELOG.md         # Historique des versions
├── LICENSE                  # GPL-3.0
└── README.md                # Ce fichier
```

---

## 🔧 Dépannage

### Le script échoue avec "Espace disque insuffisant"

```bash
# Vérifier l'espace disponible
df -h /

# Nettoyer manuellement le cache pacman
sudo paccache -rk1

# Supprimer les vieux journaux
sudo journalctl --vacuum-size=100M
```

### Erreur "Btrfs non détecté"

Le script fonctionne aussi sur d'autres systèmes de fichiers, mais les fonctionnalités Btrfs seront désactivées.

```bash
# Vérifier le système de fichiers
findmnt -n -o FSTYPE /
```

### Les snapshots Snapper ne fonctionnent pas

```bash
# Vérifier l'installation de Snapper
sudo pacman -S snapper

# Créer une configuration pour root
sudo snapper -c root create-config /

# Vérifier les snapshots existants
sudo snapper list
```

### Le timer systemd ne s'exécute pas

```bash
# Vérifier le statut
systemctl status system-maintenance.timer

# Réactiver le timer
sudo systemctl enable --now system-maintenance.timer

# Voir les prochaines exécutions
systemctl list-timers
```

---

## 🤝 Contribution

Les contributions sont les bienvenues ! Voici comment participer :

1. 🍴 **Fork** le projet
2. 🔧 **Créez une branche** (`git checkout -b feature/AmazingFeature`)
3. 💾 **Commitez** vos changements (`git commit -m 'Add AmazingFeature'`)
4. 📤 **Push** vers la branche (`git push origin feature/AmazingFeature`)
5. 🎉 **Ouvrez une Pull Request**

### Guidelines

- ✅ Suivre le style de code existant
- ✅ Tester sur Arch Linux récent
- ✅ Documenter les nouvelles fonctionnalités
- ✅ Mettre à jour le CHANGELOG.md

---

## 📜 Licence

Ce projet est sous licence **GPL-3.0**. Voir le fichier [LICENSE](LICENSE) pour plus de détails.

```
Copyright (C) 2024 Robin Coquery (Sidix130)

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License.
```

---

## 🙏 Remerciements

- **Arch Linux** : Pour cette distribution exceptionnelle
- **Btrfs** : Pour le système de fichiers moderne
- **Communauté Arch** : Pour les outils comme `pacman`, `reflector`, `snapper`

---

## 📬 Contact & Support

- 🐛 **Issues** : [GitHub Issues](https://github.com/sidix130/arch-janitor/issues)
- 💬 **Discussions** : [GitHub Discussions](https://github.com/sidix130/arch-janitor/discussions)
- 📧 **Email** : robin.coquery@gmail.com
- 📞 **Discord** : https://discord.com/sidix_51/381169379515301899
- 📱 **Telegram** : https://t.me/sidix_51

---

<div align="center">

**⭐ Si ce projet vous aide, n'hésitez pas à lui donner une étoile !**

⋆༺𓆩[Sidix130](https://github.com/sidix130)𓆪༻⋆
</div>