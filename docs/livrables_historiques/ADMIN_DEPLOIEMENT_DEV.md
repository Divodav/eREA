# eREA Admin — module statique DEV

Le contenu de `eREA-Admin-DEV.zip` correspond au build React/Vite pour **REA DEV**. Décompresser puis servir `index.html` et `assets/` sur un hébergement HTTPS avec une règle qui renvoie toute route applicative vers `index.html` (par exemple `/pros/*` ou `/orders/*`). Le dossier source reste dans `apps/erea_admin/`.

Ce build contient l’URL et la clé **publique** Supabase DEV ; il ne doit pas être présenté comme une version de production. L’accès exige un compte Admin autorisé et un facteur TOTP AAL2. Le compte initial de recette et son secret TOTP sont conservés dans `.local/dev-admin-access.txt`, hors de l’archive et hors Git.

Pour publier à une nouvelle adresse, configurer cette adresse dans les redirections Supabase Auth et dans `ALLOWED_ORIGINS` des Edge Functions, puis reconstruire et redéployer les fonctions. L’invitation d’administrateurs par email demande aussi la variable serveur `ADMIN_URL` (définie sur `https://admin.erea-app.com` pour la production).

Contrôles effectués : 4 tests Node réussis, build Vite réussi, connexion TOTP et lecture de pièces KYC et litige privées sous AAL2 vérifiées dans le navigateur. Une pièce jointe de litige est refusée avant MFA et son accès est journalisé. Aucune donnée personnelle réelle ne figure dans la recette DEV.
