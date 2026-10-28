import fs from 'node:fs';
const capture=fs.readFileSync('.local/mfa-capture.txt','utf8');
const match=capture.match(/"secret"\s*:\s*"([A-Z2-7]+)"/);
if (!match) throw Error('The UI has not produced a TOTP enrollment secret.');
const account=JSON.parse(fs.readFileSync('.local/dev-admin.json','utf8'));
account.totp_secret=match[1];fs.writeFileSync('.local/dev-admin.json',JSON.stringify(account,null,2));
fs.writeFileSync('.local/dev-admin-access.txt',`eREA Admin DEV\nEmail : ${account.email}\nMot de passe : ${account.password}\nClé TOTP à ajouter dans votre application d’authentification : ${account.totp_secret}\nNe partagez pas ce fichier. Il est exclu de Git et des livrables.\n`);
console.log('DEV TOTP enrollment recorded privately; no secret printed.');
