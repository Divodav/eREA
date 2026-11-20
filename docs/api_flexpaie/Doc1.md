Dans le cadre de l'intégration de l'environnement de production du marchand (code marchand) SCOPA à la plateforme FlexPaie, vous trouverez ci-dessous les informations techniques nécessaires ainsi que les fichiers d'API.
Nb. Code marchand : SCOPA

🔗 Endpoints API

Ces adresses permettent de communiquer directement avec notre système de paiement :

Paiement Mobile Money
https://backend.flexpay.cd/api/rest/v1/paymentService *
→ Déclenche une transaction via les opérateurs Mobile Money connectés à FlexPaie.

Paiement par Carte Bancaire
https://cardpayment.flexpay.cd/v1.1/pay
→ Utilisé pour initier les paiements effectués par carte bancaire.

Vérification de Transaction
https://apicheck.flexpaie.com/api/rest/v1/check/ORDER_NUMBER_A_REMPLACER
→ Vérifie le statut d'une transaction (réussie, échouée, en attente) selon le numéro de commande généré lors de l'appel initial.

🔐 Authentification

Token d'accès (Bearer) :

Bearer [REDACTED — stocker uniquement dans Supabase Secrets]

→ Ce jeton est indispensable pour authentifier vos appels API et sécuriser les échanges entre votre système et FlexPaie.