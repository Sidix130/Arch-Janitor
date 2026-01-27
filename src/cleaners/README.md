# 🧹 Cleaners - Scripts de Nettoyage

Ce répertoire contient les scripts de nettoyage spécialisés pour le projet Arch Janitor.

## 📋 Scripts disponibles

### 1. `arch_cleaner.sh`
**Nettoyage système général pour Arch Linux**

Script de maintenance générale qui nettoie les éléments courants d'un système Arch Linux.

**Caractéristiques:**
- Nettoyage du cache pacman
- Suppression des paquets orphelins
- Nettoyage des logs système
- Rapport d'espace disque avant/après
- Création automatique de logs

**Utilisation:**
```bash
./arch_cleaner.sh
```

**Permissions requises:** Utilisateur normal (pas root)

**Logs:** `~/arch_cleaner_YYYYMMDD_HHMMSS.log`

---

### 2. `clean_antigravity.sh`
**Nettoyage sélectif des cache antigravity Python**

Script modulaire et idempotent pour nettoyer les fichiers cache liés au module Python `antigravity` (easter egg Python).

**Caractéristiques:**
- **Modulaire**: 4 modules indépendants sélectionnables
- **Idempotent**: Peut être exécuté plusieurs fois sans erreur
- **Sélectif**: Ciblage précis des fichiers à nettoyer
- **Sécurisé**: Mode dry-run par défaut
- **Documenté**: Logs détaillés et rapport final

**Modules disponibles:**
- `--temp`: Cache temporaire (/tmp, .cache)
- `--containers`: Overlays Docker/Podman
- `--trash`: Fichiers dans la corbeille
- `--umu`: Cache UMU/SteamRT (runtime Steam)

**Utilisation:**
```bash
# Mode simulation (défaut - aucune suppression)
./clean_antigravity.sh -n --temp

# Nettoyer cache temporaire (réel)
./clean_antigravity.sh -f --temp

# Nettoyer plusieurs modules
./clean_antigravity.sh -f --temp --trash

# Tout nettoyer
./clean_antigravity.sh -f --all

# Mode verbeux
./clean_antigravity.sh -f --temp -v

# Aide complète
./clean_antigravity.sh --help
```

**Options principales:**
- `-n, --dry-run`: Mode simulation (par défaut)
- `-f, --force`: Exécution réelle des suppressions
- `-v, --verbose`: Mode verbeux
- `-a, --all`: Nettoyer tous les modules
- `--log FILE`: Fichier de log personnalisé

**Permissions requises:** Utilisateur normal

**Logs:** `/tmp/antigravity_cleanup_YYYYMMDD_HHMMSS.log`

**Fichiers ciblés:**
- Cache temporaire: 2 fichiers (~123B)
- Overlays conteneurs: ~21 fichiers (~20KB)
- Corbeille: 4 fichiers (~5KB)
- UMU/SteamRT: 3 fichiers (~1.8KB)

---

## 🏗️ Structure du projet

```
arch-janitor/
├── src/
│   ├── cleaners/          # Scripts de nettoyage spécialisés (ici)
│   ├── heath-check/       # Scripts de vérification santé système
│   └── repair/            # Scripts de réparation
├── cron/                  # Scripts automatisés
└── arch-janitor.sh        # Script principal
```

---

## 🔒 Bonnes pratiques

1. **Toujours tester en mode dry-run d'abord**
   ```bash
   ./clean_antigravity.sh -n --all
   ```

2. **Vérifier les logs après exécution**
   ```bash
   cat /tmp/antigravity_cleanup_*.log
   ```

3. **Ne pas exécuter en tant que root**
   - Ces scripts sont conçus pour s'exécuter en utilisateur normal
   - Ils utiliseront sudo si nécessaire pour certaines opérations

4. **Sauvegarde avant nettoyage agressif**
   - Particulièrement pour `--containers` qui peut affecter des conteneurs actifs

---

## 📝 Notes

- Les scripts dans ce répertoire sont **autonomes** et peuvent être exécutés indépendamment
- Ils suivent les conventions de nommage et de structure du projet Arch Janitor
- Chaque script génère ses propres logs pour traçabilité
- Mode dry-run par défaut pour éviter les suppressions accidentelles

---

## 🔧 Développement

Pour ajouter un nouveau script de nettoyage:

1. Créer le script dans ce répertoire
2. Le rendre exécutable: `chmod +x script.sh`
3. Suivre les conventions:
   - Mode dry-run par défaut
   - Logs détaillés
   - Gestion des erreurs
   - Rapport final
4. Documenter dans ce README

---

## 📄 Licence

Ces scripts font partie du projet Arch Janitor.
Licence: GPL v3
