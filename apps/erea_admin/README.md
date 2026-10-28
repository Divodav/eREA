# eREA Admin — console React 2.0

Console Vite/React DEV avec charte sombre jaune/noir, Supabase Auth, MFA TOTP obligatoire et quatre rôles. Les décisions sensibles utilisent des RPC/Edge Functions contrôlées et un journal d’audit. Le navigateur n’embarque que l’URL et la clé publique.

Depuis ce dossier : `npm ci`, `npm test`, `npm exec vite build -- --mode development`, puis `npm exec vite preview -- --host 127.0.0.1 --port 4173` pour vérifier le build statique ou `npm run dev -- --host 127.0.0.1` pour développer. Le build DEV statique est destiné à l’URL locale ; l’adresse HTTPS d’hébergement officielle de production est `https://admin.erea-app.com` (définissant la variable `ADMIN_URL` requise pour les invitations Admin par email et les origines autorisées dans Supabase). Les documents KYC et pièces de litige sont privés et ne s’ouvrent que via une URL signée 120 secondes après contrôle MFA et audit. Les vues s’actualisent par événement Supabase ou, si le WebSocket échoue, par lecture toutes les 15 secondes.

Accès initial DEV privé : `../../.local/dev-admin-access.txt`. Ne l’inclure dans aucune archive. Les données de recette fictives sont identifiées par le préfixe « Recette DEV ».

## Lancer Admin en local

Dans PowerShell, depuis la racine du projet :

```powershell
cd apps/erea_admin
npm ci
if (-not (Test-Path .env.local)) { Copy-Item .env.example .env.local }
npm run dev -- --host 127.0.0.1
```

Ouvrir `http://127.0.0.1:3000/`. `npm ci` n’est nécessaire qu’à la première installation ou après une modification des dépendances. La fenêtre PowerShell doit rester ouverte pendant l’utilisation. Le compte Admin DEV et son facteur TOTP sont indiqués dans le fichier privé `.local/dev-admin-access.txt` à la racine du projet.
