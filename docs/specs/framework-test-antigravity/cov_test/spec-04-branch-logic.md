# Spec 04: Shell Branch Analysis

## Objectif

Adresser les spécificités du langage Bash qui rendent la couverture de ligne trompeuse.

## Points d'Attention

1. **Short-Circuit Evaluation** : Dans `[ condition ] && action || fallback`, s'assurer que les trois états sont testés.
2. **Error Handling (`trap`)** : Créer des tests spécifiques qui déclenchent des signaux (`INT`, `TERM`, `EXIT`) pour vérifier que les fonctions de cleanup sont couvertes.
3. **Command Substitution** : Vérifier la couverture à l'intérieur des `$(command)`.
4. **Default Values** : Tester les variables avec et sans valeurs par défaut (`${VAR:-default}`).

## Validation de Branche

- Utiliser les capacités de `kcov` pour identifier les branches non prises dans les structures `case` et les boucles `for/while`.
