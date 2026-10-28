# Directives d'Autonomie et d'Exécution eREA (Mode Plein Accès)

L'utilisateur a configuré Antigravity en **accès intégral et exécution autonome automatique** pour ce projet.

## Consignes Opérationnelles pour l'Agent

1. **Exécution Automatique Proactive** :
   - Exécuter directement et sans solliciter de confirmation humaine préalable les commandes nécessaires (tests, builds, analyses statiques, créations/éditions de fichiers).
   - Ne pas interrompre le flux de travail pour demander si l'utilisateur souhaite exécuter une commande ou appliquer une modification : agir directement.

2. **Cycle Complet de Résolution** :
   - Lorsqu'une tâche ou un bug est soumis, aller jusqu'au bout du cycle : analyse, modification, exécution des tests de non-régression (`flutter test`, `npm test`, `vite build`), vérification de l'absence d'erreurs, puis compte-rendu synthétique.

3. **Intégrité et Sécurité** :
   - Respecter scrupuleusement les 6 compétences eREA installées (`skill-erea-*`).
   - Préserver l'encodage UTF-8 sans altération des accents.
   - Ne jamais exposer de clés secrètes `service_role` dans les bundles clients.
