# Livraison eREA 2.0.2 — 30 septembre 2026 (Maquette Interactive Standalone — Modèles Écrans)

## Fichiers

| Livrable | Usage | SHA-256 |
| --- | --- | --- |
| `eREA-Client-DEV.apk` | Android 7.0+ ; `com.rea.rea_client`, version 2.0.2 (code 4) — Maquette interactive Atelier Éclat (C-01, C-02, C-05, C-09) | `DE5D07ED55B889C9A7E646388024C204FDAA1F68EE2DDE2A0C5216C3CBDC4D7A` |
| `eREA-Pro-DEV.apk` | Android 7.0+ ; `com.rea.pro`, version 2.0.2 (code 4) — Maquette interactive Kinshasa Beauty Craft (P-08, P-09, P-10, P-15) | `C03A70652F920006FF0CB391B8B93EDA844DE2C978CB3BC8381E1B384AE42E4A` |
| `eREA-Admin-DEV.zip` | Site statique React 18/Vite relié à REA DEV avec mode Démo Standalone (A-03) | `18F0E1C32B5C2C69CA30887F90ADB6DE5ADBFE06247C9CDF828ADE1182779C2E` |

Les deux APK sont signés par des certificats **DEV** distincts et `apksigner` valide leur signature v2. Le ZIP Admin contient uniquement `index.html`, les actifs statiques et `ADMIN_DEPLOIEMENT_DEV.md`. L’intégrité des trois archives et l’absence de la clé `service_role` ont été vérifiées. Les fichiers de signature et les identifiants Admin de recette restent dans `.local/`, hors des livrables.

Les APK 2.0.2 démarrent directement en mode **Maquette Interactive Débranchée** conformément aux directives de conception UX/UI basées sur `Modèles écrans`. Supabase est débranché au démarrage pour permettre une revue complète et fluide sans dépendre du réseau ou des identifiants distants.

## Recette réalisée

- Documents source `CDC.md`, `Parcours.md` et `Ecrans.md` lus intégralement ; 79 écrans/états tracés dans `docs/COUVERTURE_ECRANS.md`.
- REA DEV reconstruit à partir de `supabase/schema/` après sauvegarde récupérable de l’ancien environnement ; 23 tables et 8 Edge Functions actives. REA PROD est intact.
- Contrats SQL complets passés sous transaction avec rollback le 30 septembre, y compris RLS, MFA/RBAC, dispatch séquentiel, wallet, commission unique, devise et historique Pro.
- 16 contrôles API réels DEV réussis, consignés dans `recette-api.json`. L’historique Pro paginé a été testé sur DEV avec filtres de type/statut, isolation Client/Pro et rejet d’une taille de page excessive. Aucun paiement Flexpaie réel déclenché.
- Flutter : `flutter analyze` sans erreur et 5 tests réussis ; les deux builds release ont réussi.
- Admin : 4 tests Node, build Vite, prévisualisation statique HTTP (racine, route profonde et actif JavaScript), connexion TOTP AAL2, affichage des données DEV et ouverture de documents KYC et litige privés dans le navigateur vérifiés. Le document de litige renvoie 403 avant MFA et 200 sous AAL2 avec trace d’audit.

## État d’exploitation

Ces fichiers sont des **versions DEV de recette**, installables ou déployables pour les parcours disponibles. Aucune installation sur téléphone physique n’a été vérifiée : aucun appareil Android n’était connecté. Les parcours à domicile attendent les clés Google Maps Android et Google Routes serveur ; les notifications push attendent Firebase ; Google/Apple attendent la configuration OAuth. L’adresse HTTPS d’Admin et les origines autorisées sont encore à définir. Une recharge Flexpaie réelle, les textes juridiques, les tarifs définitifs et les coordonnées du support restent à valider avant une exploitation publique.

Le build Admin peut être servi localement. Pour un hébergement public, suivre `ADMIN_DEPLOIEMENT_DEV.md` et reconstruire après configuration de l’origine. Les informations de connexion Admin DEV se trouvent dans `.local/dev-admin-access.txt` et ne doivent pas être copiées vers un hébergement ou distribuées avec les APK.

Le 30 septembre, les huit Edge Functions ont été redéployées sur REA DEV ; le schéma complet et les contrôles API après déploiement passent. Avec le CLI 2.118.0, la configuration API, base et Storage est synchronisée ; trois réglages du pooler/SMS ne sont pas modifiables par `config push`. La synchronisation a désactivé Storage Analytics, auparavant indiqué actif, et Supabase a refusé sa réactivation sans offre payante (HTTP 402). Les buckets KYC et litiges utilisés par l’application ont été recontrôlés et fonctionnent.
