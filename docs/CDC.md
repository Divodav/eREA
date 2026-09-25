CAHIER DES CHARGES COMPLET — eREA
1. PRODUCT VISION
Nom du produit
eREA
Positionnement
eREA est une marketplace mobile de services de grooming & beauty à la demande.
Elle met en relation :
Client → Professionnel → Service → Paiement → Évaluation
Le concept repose sur une expérience proche des applications de mobilité comme Uber/Yango :
Discover → Choose → Book → Pay → Enjoy → Rate
Le document source positionne clairement le produit comme une marketplace H2H — Human to Human — et non comme un simple annuaire de coiffeurs.
Vision à long terme
La coiffure homme constitue le point d'entrée du produit.
À terme, eREA doit devenir une marketplace beaucoup plus large :
Beauty & Grooming Marketplace
avec notamment :
•	coiffure homme ;
•	coiffure femme ;
•	nails ;
•	barber premium ;
•	makeup ;
•	lashes ;
•	brows ;
•	esthétique ;
•	massage ;
•	spa ;
•	personal grooming.
Cette architecture d'extension est déjà prévue dans le document source.
2. EXECUTIVE SUMMARY
eREA permet à un client de rechercher un professionnel de beauté disponible autour de lui, de consulter son profil, ses spécialités, ses tarifs, ses avis et sa localisation approximative.
Le client peut :
•	réserver immédiatement ;
•	programmer un rendez-vous ;
•	aller chez le professionnel ;
•	demander une prestation à domicile ;
•	éventuellement demander une prestation dans un hôtel ou une entreprise ;
•	payer le prestataire;
•	suivre sa réservation ;
•	évaluer le professionnel.
Le professionnel peut :
•	créer son profil ;
•	passer un processus KYC/KYB ;
•	présenter ses compétences ;
•	publier son portfolio ;
•	définir ses services ;
•	fixer ses prix ;
•	définir sa zone de déplacement ;
•	gérer ses disponibilités ;
•	accepter/refuser les demandes ;
•	suivre ses revenus ;
•	recevoir ses paiements.
Ces fonctions correspondent au cœur du document fourni.
3. BUSINESS MODEL
eREA fonctionne comme une marketplace.
Les trois acteurs
Client
↓
Professionnel
↓
eREA
eREA génère principalement ses revenus grâce à une commission sur les transactions.
Le document prévoit plusieurs modèles :
Modèle A
Commission différente selon le type de professionnel.
Exemple proposé dans le document :
•	30 % — coiffeur individuel ;
•	18 % — salon de coiffure.
4. PERSONAS
Persona 1 — Client
Personne recherchant :
•	un coiffeur ;
•	une coiffeuse ;
•	un professionnel des ongles ;
•	plus tard d'autres services beauté.
Ses besoins :
•	proximité ;
•	disponibilité ;
•	prix transparent ;
•	confiance ;
•	qualité ;
•	réservation rapide.
Persona 2 — Professionnel indépendant
Exemple :
Coiffeur travaillant seul et pouvant recevoir des clients ou se déplacer.
Il cherche :
•	nouveaux clients ;
•	visibilité ;
•	gestion des rendez-vous ;
•	paiement ;
•	réputation.
Persona 3 — Salon
Un salon possédant plusieurs professionnels.
À terme, le système devra pouvoir gérer :
•	salon ;
•	employés ;
•	services ;
•	planning ;
•	revenus ;
•	plusieurs postes de travail.
Persona 4 — Administration eREA
Elle gère :
•	utilisateurs ;
•	professionnels ;
•	KYC ;
•	paiements ;
•	réservations ;
•	commissions ;
•	litiges ;
•	statistiques.
5. USER JOURNEYS
Client
Inscription
→ localisation
→ choix du service
→ recherche
→ comparaison
→ profil professionnel
→ choix du service
→ choix du lieu
→ maintenant/programmé
→ prix final
→ réservation
→ prestation
→ paiement
→ évaluation.
Professionnel
Inscription
→ KYC
→ validation
→ profil
→ portfolio
→ services
→ prix
→ disponibilités
→ réception booking
→ acceptation
→ prestation
→ paiement
→ revenus.
6. CATÉGORIES
Phase 1 — Coiffure homme
•	Coupe classique
•	Fade
•	Skin fade
•	Taper fade
•	Afro
•	Dégradé
•	Coupe enfant
•	Barbe
•	Taille de barbe
•	Shampoing
•	Coupe + barbe
•	Coloration
•	Traitement capillaire
Phase 2 — Coiffure femme
•	Tresses
•	Braids
•	Cornrows
•	Vanilles
•	Locks
•	Pose perruque
•	Coiffure événementielle
•	Défrisage
•	Coloration
•	Soins capillaires
Phase 3 — Nails & Beauty
•	Manucure
•	Pédicure
•	Gel
•	Acrylic
•	Nail art
•	Pose capsules
•	Retrait
•	Soins des mains
•	Soins des pieds
Ces catégories et prestations sont reprises du document fourni.
7. APPLICATIONS À CONSTRUIRE
Je recommande cette architecture :
📱 eREA
Application client.
📱 eREA Pro
Application professionnelle.
💻 eREA Admin
Back-office d'administration.
Les trois interfaces correspondent aux trois applications/espaces prévus dans le document.
8. eREA — APPLICATION CLIENT
Accueil
Message principal :
De quoi avez-vous besoin aujourd'hui ?
Catégories visuelles :
•	✂️ Haircut
•	🧔 Beard
•	💇 Braids
•	💅 Nails
•	🏠 Home Service
L'écran d'accueil doit être très visuel et orienté vers l'action, conformément à l'approche UX du document.
9. RECHERCHE
Le client peut rechercher :
Par service
Coupe homme
Par professionnel
Kevin Barber
Par proximité
Professionnels près de moi
Par disponibilité
Disponible maintenant
Par prix
5 $ → 20 $
Par mode
Chez le professionnel
À domicile
10. RÉSULTATS
Chaque professionnel affiche :
•	photo ;
•	nom ;
•	badge KYC ;
•	spécialités ;
•	note ;
•	nombre de prestations ;
•	prix ;
•	distance approximative ;
•	temps estimé ;
•	disponibilité ;
•	frais éventuels de déplacement.
Ces informations font partie du modèle de découverte défini dans le document.
11. PROFIL PROFESSIONNEL
Le profil comprend :
Identité
•	photo ;
•	nom ;
•	badge de vérification.
Profession
•	spécialités ;
•	expérience ;
•	certifications ;
•	statut professionnel.
Services
•	prestations ;
•	durée ;
•	prix.
Portfolio
•	photos de réalisations.
Réputation
•	note ;
•	nombre d'avis ;
•	nombre de prestations.
Localisation
•	zone approximative ;
•	distance ;
•	possibilité de déplacement.
12. KYC / TRUST
Le KYC est un élément stratégique d'eREA.
Le document prévoit trois niveaux.
Niveau 1 — Identité
•	nom complet ;
•	prénom ;
•	date de naissance ;
•	téléphone ;
•	e-mail ;
•	adresse ;
•	ville ;
•	photo ;
•	pièce d'identité ;
•	selfie ;
•	téléphone vérifié.
Niveau 2 — Professionnel
•	expérience ;
•	spécialités ;
•	portfolio ;
•	photos ;
•	certifications/documents professionnels ;
•	adresse du salon ;
•	statut :
o	indépendant ;
o	employé ;
o	propriétaire.
Niveau 3 — Vérification
•	vérification identité ;
•	vérification document ;
•	selfie/liveness ;
•	téléphone ;
•	validation ;
•	contrôle professionnel.
13. BADGES
Trois niveaux peuvent être utilisés :
Identity Verified
Identité vérifiée.
Professional Verified
Informations professionnelles vérifiées.
Premium Professional
Professionnel répondant aux critères premium définis par eREA.
Important :
Le badge ne doit pas être présenté comme une garantie absolue de qualité.
Il indique uniquement que certains éléments ont été vérifiés selon les critères eREA.
14. RATING & REVIEWS
Après une prestation :
⭐ 1 à 5
Critères facultatifs :
•	qualité ;
•	ponctualité ;
•	professionnalisme ;
•	propreté ;
•	rapport qualité/prix.
Le professionnel peut également évaluer le client.
Protection contre les abus
Prévoir :
•	détection de faux comptes ;
•	faux avis ;
•	revenge reviews ;
•	spam ;
•	manipulation des notes.
15. PRICING ENGINE
Le prix final ne doit pas être simplement un prix fixe.
Le moteur doit pouvoir calculer :
Base Price
•	
Professional Level
•	
Location Fee
•	
Home Service Fee
•	
Urgency Fee
•	
Additional Services
=
TOTAL
Le prix final doit être affiché avant confirmation de la réservation.
Fonctionnalités futures
•	promotions ;
•	coupons ;
•	packages ;
•	abonnements ;
•	prix premium ;
•	tarification dynamique.
La tarification dynamique de type Uber est explicitement à garder pour une phase future, pas pour le MVP.
16. BOOKING ENGINE
Le professionnel définit :
•	jours disponibles ;
•	horaires ;
•	pauses ;
•	congés ;
•	jours fériés ;
•	durée des services ;
•	capacité quotidienne.
Le système doit empêcher :
•	double booking ;
•	réservation pendant une indisponibilité ;
•	réservation trop longue pour le créneau disponible.
Deux modes :
Instant Booking
Réservation immédiate.
Scheduled Booking
Réservation programmée.
17. DEUX MODES DE PRESTATION
Chez le professionnel
Le client se déplace vers :
📍 Salon / adresse professionnelle
À domicile
Le professionnel se déplace vers :
📍 Client
Extension possible
•	hôtel ;
•	entreprise ;
•	événement.
Le document prévoit effectivement cette possibilité.
18. GÉOLOCALISATION
Le système doit gérer :
•	localisation client ;
•	localisation professionnelle ;
•	salons à proximité ;
•	rayon de service ;
•	zone de déplacement ;
•	distance ;
•	estimation du temps d'arrivée.
Confidentialité
L'adresse personnelle exacte du professionnel ne doit pas être exposée inutilement.
Pour une prestation à domicile, l'adresse du client n'est communiquée au professionnel que lorsque cela devient nécessaire pour la réservation.
19. PAIEMENT
eREA doit avoir une architecture permettant :
•	Mobile Money ;
•	carte bancaire ;
•	portefeuille électronique ;
•	éventuellement cash selon les règles de la plateforme.
Flux cible :
Client
↓
Paiement
↓
Plateforme / Settlement
↓
Professionnel
Le système doit gérer :
•	commission ;
•	remboursement ;
•	annulation ;
•	no-show ;
•	litige ;
•	payout ;
•	historique financier.
L'architecture doit permettre d'ajouter plusieurs PSP ultérieurement.
20. COMMISSION
La commission est configurable.
Elle peut dépendre :
•	du type de professionnel ;
•	de la catégorie ;
•	du niveau du professionnel ;
•	du modèle économique choisi.
Le système doit enregistrer séparément :
•	prix brut ;
•	commission eREA ;
•	frais ;
•	montant professionnel ;
•	remboursement ;
•	ajustement.
21. PORTEFEUILLE PROFESSIONNEL
Je reprends ici ton idée initiale, mais en l'intégrant au modèle financier du document.
Le professionnel possède un portefeuille eREA Pro permettant de suivre :
•	solde ;
•	revenus ;
•	commissions ;
•	transactions ;
•	payouts.
Le système doit éviter qu'une simple modification côté application permette de falsifier un solde.
Toutes les opérations financières critiques doivent être validées côté serveur.
22. TRUST & SAFETY
Le système doit intégrer :
•	KYC ;
•	téléphone vérifié ;
•	signalement ;
•	blocage ;
•	gestion des incidents ;
•	plaintes ;
•	litiges ;
•	historique des prestations ;
•	preuve de prestation ;
•	politique d'annulation ;
•	politique no-show ;
•	blacklist interne ;
•	détection de fraude.
Pour les prestations à domicile, des mécanismes de sécurité supplémentaires doivent être prévus pour les deux parties.
23. MESSAGERIE & APPEL
eREA doit permettre :
•	chat client/professionnel ;
•	envoi de messages ;
•	éventuellement photos ;
•	appel.
L'appel doit idéalement utiliser un système permettant de ne pas exposer inutilement les numéros personnels.
24. eREA PRO
Dashboard
Le professionnel voit :
•	réservations ;
•	prochain rendez-vous ;
•	revenus ;
•	commissions ;
•	note ;
•	statistiques.
Menus
1.	Accueil
2.	Réservations
3.	Calendrier
4.	Services
5.	Portfolio
6.	Revenus
7.	Payout
8.	Avis
9.	Notifications
10.	Profil
11.	Paramètres
25. eREA ADMIN
Le back-office permet :
•	gestion utilisateurs ;
•	gestion professionnels ;
•	KYC ;
•	catégories ;
•	services ;
•	prix ;
•	commissions ;
•	bookings ;
•	paiements ;
•	remboursements ;
•	disputes ;
•	ratings ;
•	suspension ;
•	promotions ;
•	KPI.
Cette structure reprend directement les responsabilités prévues dans le document.
26. ARCHITECTURE TECHNIQUE
Architecture retenue
Frontend
Flutter / Dart
Backend
Supabase
avec :
•	Supabase Auth ;
•	PostgreSQL ;
•	Row Level Security ;
•	Storage ;
•	Realtime ;
•	Edge Functions.
Architecture globale
                    eREA CLIENT
                        │
                        │
                        ▼
                 ┌─────────────┐
                 │   SUPABASE  │
                 │             │
                 │ Auth        │
                 │ PostgreSQL  │
                 │ Storage     │
                 │ Realtime    │
                 │ Edge Func.  │
                 └─────────────┘
                        ▲
                        │
                        ▼
                    eREA PRO

                        ▲
                        │
                        ▼
                  eREA ADMIN
Cette architecture correspond bien à l'objectif Mobile First + Africa First + Scalable + Secure + API First du document.
27. STRUCTURE FLUTTER
Je recommande un monorepo Flutter afin de partager :
•	design system ;
•	modèles ;
•	composants UI ;
•	logique commune ;
•	services Supabase ;
•	gestion des erreurs ;
•	utilitaires.
Par exemple :
erea/
│
├── apps/
│   ├── erea_client/
│   ├── erea_pro/
│   └── erea_admin/
│
├── packages/
│   ├── erea_ui/
│   ├── erea_core/
│   ├── erea_models/
│   ├── erea_auth/
│   ├── erea_maps/
│   ├── erea_payments/
│   └── erea_supabase/
│
└── supabase/
    ├── migrations/
    ├── functions/
    └── seed/
Cela permettra de conserver une seule identité technique et visuelle.
28. SUPABASE
Supabase Auth
Gestion :
•	inscription ;
•	connexion ;
•	téléphone ;
•	e-mail ;
•	récupération mot de passe ;
•	sessions.
PostgreSQL
Base principale.
Storage
Pour :
•	photos de profil ;
•	portfolio ;
•	documents KYC ;
•	justificatifs ;
•	photos de prestations.
Important
Les documents KYC ne doivent pas être stockés dans un bucket public.
Ils doivent être protégés par des règles d'accès strictes.
Realtime
Pour :
•	booking ;
•	changement de statut ;
•	chat ;
•	notifications temps réel.
Edge Functions
Pour les opérations sensibles :
•	paiement ;
•	confirmation PSP ;
•	calcul financier ;
•	commission ;
•	payout ;
•	validation de webhooks ;
•	opérations administratives sensibles.
29. DATABASE SCHEMA
Tables principales :
users
customers
professionals
professional_documents
kyc_verifications

categories
services
professional_services
pricing

availability
addresses

bookings
booking_items

payments
payouts
commissions
transactions

ratings
reviews

notifications

conversations
messages

disputes

promotions
coupons
Ces entités sont directement alignées sur le modèle de données demandé dans le document.
30. RELATIONS PRINCIPALES
users
 ├── customers
 └── professionals

professionals
 ├── professional_documents
 ├── kyc_verifications
 ├── professional_services
 ├── availability
 ├── ratings
 └── payouts

categories
 └── services

services
 └── professional_services

customers
 └── bookings

professionals
 └── bookings

bookings
 ├── booking_items
 ├── payments
 ├── commissions
 ├── ratings
 └── disputes
31. RLS — SUPABASE
C'est un point critique.
Client
Un client peut accéder à ses propres :
•	profil ;
•	réservations ;
•	paiements ;
•	messages ;
•	évaluations.
Professionnel
Un professionnel peut accéder à ses :
•	services ;
•	réservations ;
•	disponibilités ;
•	revenus ;
•	documents autorisés.
Admin
Accès administratif contrôlé par rôle et policies spécifiques.
KYC
Les documents d'identité ne doivent jamais être accessibles à tous les utilisateurs authentifiés.
32. API / SERVICES
Avec Supabase, nous n'avons pas nécessairement besoin de construire immédiatement un serveur REST Node.js séparé.
Les fonctionnalités peuvent utiliser :
•	Supabase SDK ;
•	PostgreSQL ;
•	RPC ;
•	Edge Functions ;
•	Realtime ;
•	Storage.
Pour les opérations externes sensibles :
Flutter
   ↓
Supabase Edge Function
   ↓
PSP / service externe
   ↓
Webhook
   ↓
Supabase
   ↓
Flutter
33. FLUX DE PAIEMENT
Exemple :
Client
  ↓
Confirme réservation
  ↓
Création Payment Intent
  ↓
PSP
  ↓
Paiement
  ↓
Webhook PSP
  ↓
Edge Function
  ↓
Validation transaction
  ↓
Booking = PAID
  ↓
Prestation
  ↓
Commission
  ↓
Settlement / Payout
Le mobile ne doit jamais décider seul qu'un paiement est réussi.
La confirmation doit venir du système de paiement/serveur.
34. BOOKING FLOW
Client recherche
      ↓
Sélection service
      ↓
Sélection professionnel
      ↓
Choix maintenant / programmer
      ↓
Choix lieu
      ↓
Calcul prix
      ↓
Confirmation
      ↓
Paiement
      ↓
Professionnel reçoit demande
      ↓
ACCEPTE / REFUSE
      ↓
Booking confirmé
      ↓
Prestation
      ↓
Preuve de prestation
      ↓
Booking terminé
      ↓
Rating
35. MVP
Le document demande explicitement de ne pas construire immédiatement une plateforme gigantesque.
MUST HAVE
Client
•	inscription ;
•	connexion ;
•	profil ;
•	catégories ;
•	recherche ;
•	localisation ;
•	professionnels à proximité ;
•	profil professionnel ;
•	services ;
•	prix ;
•	disponibilité ;
•	booking ;
•	paiement ;
•	historique ;
•	rating ;
•	notifications.
Professionnel
•	inscription ;
•	KYC ;
•	profil ;
•	portfolio ;
•	services ;
•	pricing ;
•	disponibilité ;
•	accept/refuse ;
•	booking ;
•	revenus ;
•	payout.
Admin
•	utilisateurs ;
•	professionnels ;
•	KYC ;
•	services ;
•	bookings ;
•	paiements ;
•	commissions ;
•	reports.
36. SHOULD HAVE
Après le MVP :
•	chat ;
•	appel ;
•	favoris ;
•	coupons ;
•	promotions ;
•	packages ;
•	système de litiges avancé ;
•	statistiques avancées ;
•	preuve de prestation améliorée.
37. NICE TO HAVE
•	programme fidélité ;
•	parrainage ;
•	abonnement professionnel ;
•	Premium Professional ;
•	packages beauté ;
•	recommandations personnalisées.
38. FUTURE
•	tarification dynamique ;
•	IA de recommandation ;
•	makeup ;
•	massage ;
•	spa ;
•	lashes ;
•	brows ;
•	esthétique ;
•	expansion internationale.
________________________________________
39. BUSINESS MODEL CANVAS
Customer Segments
•	particuliers ;
•	professionnels indépendants ;
•	salons ;
•	professionnels beauté.
Value Proposition
Client
Trouver rapidement un professionnel vérifié, disponible et proche.
Professionnel
Trouver des clients et digitaliser son activité.
eREA
Organiser et sécuriser le marché des services beauté.
Channels
•	application ;
•	réseaux sociaux ;
•	influenceurs ;
•	salons partenaires ;
•	ambassadeurs ;
•	campagnes digitales.
Revenue
•	commissions ;
•	abonnements ;
•	services premium ;
•	promotions professionnelles.
Key Partners
•	PSP ;
•	opérateurs Mobile Money ;
•	fournisseurs KYC ;
•	cartographie ;
•	salons ;
•	influenceurs.
________________________________________
40. UNIT ECONOMICS
Les indicateurs à suivre :
Average Booking Value
= valeur moyenne d'une réservation
Take Rate
= commission eREA / GMV
Revenue per Booking
= revenu eREA par réservation
CAC
= coût d'acquisition client
LTV
= valeur vie client
Gross Booking Value
= valeur totale des prestations réservées.
Le document demande également de suivre la fréquence de réservation, les annulations et la rétention.
________________________________________
41. GO-TO-MARKET
Phase 1
Kinshasa — Coiffure homme
Objectif :
•	recruter les premiers professionnels ;
•	tester le booking ;
•	tester le paiement ;
•	tester le KYC ;
•	comprendre les comportements.
Phase 2
Kinshasa — Femme + Braids + Nails
Phase 3
Expansion :
•	Lubumbashi ;
•	Kolwezi ;
•	autres villes ;
•	autres pays africains.
Cette progression correspond au plan du document.
42. KPI DU CEO
Dashboard eREA :
•	GMV ;
•	Revenue ;
•	Take Rate ;
•	nombre de bookings ;
•	bookings terminés ;
•	taux d'annulation ;
•	panier moyen ;
•	professionnels actifs ;
•	clients actifs ;
•	clients récurrents ;
•	rétention client ;
•	rétention professionnel ;
•	note moyenne ;
•	CAC ;
•	LTV ;
•	contribution margin.
43. ROADMAP
0–3 mois
MVP
•	architecture ;
•	Flutter ;
•	Supabase ;
•	Auth ;
•	profils ;
•	KYC ;
•	services ;
•	géolocalisation ;
•	booking ;
•	paiement ;
•	rating ;
•	Admin.
3–6 mois
Product-Market Fit
•	amélioration UX ;
•	acquisition ;
•	analytics ;
•	optimisation conversion ;
•	fidélisation.
6–12 mois
Expansion produit
•	coiffure femme ;
•	nails ;
•	promotions ;
•	packages ;
•	fonctionnalités avancées.
12–24 mois
Expansion géographique
•	nouvelles villes ;
•	nouveaux marchés africains.
Le calendrier général reprend la roadmap demandée dans le document.
44. CHARTE GRAPHIQUE eREA
C'est ici que nous conservons notre travail précédent.
Couleur principale
Jaune eREA
#FFC400
Couleur signature.
Noir
#111111
Anthracite
#292929
Gris clair
#F5F5F5
Blanc
#FFFFFF
________________________________________
45. TYPOGRAPHIE
Titres
Montserrat
Interface
Inter
________________________________________
46. DESIGN PRINCIPLES
L'interface doit être :
Simple → Rapide → Visuelle → Locale → Premium
Comme demandé dans le document.
Mais visuellement, eREA doit reprendre l'esprit de l'enseigne que tu m'as montrée :
Noir + Jaune + contraste fort + identité urbaine.
Sans transformer toute l'application en interface noire.
Ratio recommandé
•	70 % blanc/gris ;
•	20 % noir/anthracite ;
•	10 % jaune.
Le jaune devient l'élément immédiatement reconnaissable d'eREA.
________________________________________
47. DESIGN DES BOUTONS
Primary
🟡 Jaune #FFC400
Texte noir.
Réserver maintenant
Secondary
⚫ Noir #111111
Texte blanc.
Voir le profil
Danger
Utiliser une couleur d'erreur distincte uniquement pour :
•	annulation ;
•	erreur ;
•	suppression ;
•	problème de paiement.
________________________________________
48. IDENTITÉ eREA PRO
Même identité graphique.
Mais l'interface professionnelle peut utiliser davantage :
Noir + Anthracite
avec le jaune pour les actions importantes.
Logo :
eREA PRO
________________________________________
49. ÉCRANS PRINCIPAUX eREA CLIENT
Onboarding
1.	Splash
2.	Présentation
3.	Localisation
4.	Inscription
5.	Connexion
Application
1.	Accueil
2.	Recherche
3.	Catégories
4.	Résultats
5.	Carte
6.	Profil professionnel
7.	Service
8.	Disponibilité
9.	Choix du lieu
10.	Résumé
11.	Paiement
12.	Confirmation
13.	Suivi booking
14.	Historique
15.	Favoris
16.	Chat
17.	Rating
18.	Profil
19.	Support.
________________________________________
50. ÉCRANS eREA PRO
1.	Onboarding
2.	Inscription
3.	KYC
4.	Vérification
5.	Dashboard
6.	Profil
7.	Portfolio
8.	Services
9.	Prix
10.	Calendrier
11.	Booking
12.	Navigation
13.	Revenus
14.	Payout
15.	Rating
16.	Notifications
17.	Paramètres.
________________________________________
51. ÉCRANS ADMIN
1.	Login
2.	Dashboard
3.	Utilisateurs
4.	Clients
5.	Professionnels
6.	KYC
7.	Documents
8.	Catégories
9.	Services
10.	Pricing
11.	Bookings
12.	Payments
13.	Commissions
14.	Payouts
15.	Ratings
16.	Disputes
17.	Promotions
18.	KPI
19.	Paramètres.
________________________________________
52. SÉCURITÉ
Principes :
•	Supabase Auth ;
•	RLS ;
•	Storage privé ;
•	Edge Functions ;
•	validation serveur ;
•	logs ;
•	contrôle des rôles ;
•	protection des documents KYC ;
•	vérification des webhooks ;
•	aucune confiance accordée aux données financières envoyées par Flutter.
________________________________________
53. RISQUES PRINCIPAUX
1. Contournement
Client et professionnel quittent eREA après leur première rencontre.
Réponse :
•	fidélisation ;
•	avantages ;
•	historique ;
•	protection ;
•	réputation ;
•	système de paiement.
2. Faux professionnels
Réponse :
KYC + vérification + système de signalement.
3. Faux avis
Réponse :
Seuls les clients ayant une prestation éligible peuvent noter.
4. No-show
Réponse :
Politique d'annulation + historique + pénalités éventuelles.
5. Fraude paiement
Réponse :
Webhook + Edge Functions + transaction server-side.
6. Problèmes liés aux prestations à domicile
Réponse :
KYC + localisation + partage contrôlé de l'adresse + historique + signalement.
________________________________________
54. ÉQUIPE TECHNIQUE
Pour un MVP :
Minimum
•	1 développeur Flutter ;
•	1 développeur backend/Supabase ;
•	1 UI/UX designer ;
•	1 personne produit/QA.
Dans ton cas, puisque tu codes déjà en Dart/Flutter et utilises Supabase, tu peux concentrer une grande partie de la réalisation sur Flutter + Supabase et externaliser ponctuellement le design, le paiement, le KYC ou certains aspects spécifiques.
________________________________________
55. ARCHITECTURE FINALE RETENUE
                 ┌───────────────────┐
                 │   eREA CLIENT     │
                 │ Flutter / Dart    │
                 └─────────┬─────────┘
                           │
                           │
                 ┌─────────▼─────────┐
                 │     SUPABASE      │
                 │                   │
                 │ Auth              │
                 │ PostgreSQL        │
                 │ RLS               │
                 │ Storage           │
                 │ Realtime          │
                 │ Edge Functions    │
                 └─────┬─────┬───────┘
                       │     │
              ┌────────▼┐   ┌▼────────────┐
              │ eREA PRO │   │ eREA ADMIN  │
              │ Flutter  │   │ Web/Flutter │
              └──────────┘   └─────────────┘
                       │
             ┌─────────▼──────────┐
             │ Services externes  │
             │                    │
             │ PSP                │
             │ Maps               │
             │ SMS/OTP            │
             │ KYC                │
             │ Notifications      │
             └────────────────────┘
________________________________________
56. PRIORITÉ ABSOLUE DU PRODUIT
Le document donne cette priorité :
Trust → Simplicity → Booking → Payment → Quality → Scale
Je la conserve telle quelle pour eREA.
Cela signifie que nous ne devons pas commencer par construire 50 fonctionnalités.
Le cœur du MVP est :
Un client trouve un professionnel fiable → choisit un service → voit un prix clair → réserve → paie → reçoit la prestation → évalue.
Et côté professionnel :
Un professionnel vérifié crée son profil → publie ses services → définit ses disponibilités → reçoit une demande → accepte → réalise la prestation → reçoit son revenu.
________________________________________
57. PARCOURS CENTRAL eREA
                    CLIENT
                      │
                      ▼
              "Que recherchez-vous ?"
                      │
                      ▼
                  SERVICE
                      │
                      ▼
             PROFESSIONNELS PROCHES
                      │
                      ▼
              PROFIL PROFESSIONNEL
                      │
                      ▼
                CHOISIR SERVICE
                      │
                      ▼
             MAINTENANT / PROGRAMMER
                      │
                      ▼
             CHEZ PRO / À DOMICILE
                      │
                      ▼
                  PRIX FINAL
                      │
                      ▼
                   PAIEMENT
                      │
                      ▼
               DEMANDE BOOKING
                      │
              ┌───────┴───────┐
              ▼               ▼
           ACCEPTÉ          REFUSÉ
              │
              ▼
           CONFIRMÉ
              │
              ▼
           PRESTATION
              │
              ▼
            RATING
________________________________________
58. CONCLUSION DU CAHIER DES CHARGES
eREA n'est donc pas simplement une application de coiffure.
C'est une marketplace géolocalisée de services de grooming & beauty, dont la coiffure homme constitue le premier marché.
Le document d'origine le formule également comme une évolution vers une marketplace de grooming & beauty, avec la coiffure homme comme point d'entrée.
Identité
eREA
Technologie
Dart + Flutter + Supabase
Modèle
Marketplace / commission
Marché initial
Kinshasa
Premier service
Coiffure homme
Extension
Femme → Braids → Nails → Beauty → autres villes → autres pays
Promesse
Le bon pro. Au bon endroit. Au bon moment.
Parcours
Discover → Choose → Book → Pay → Enjoy → Rate
________________________________________
Et surtout : ce cahier devient notre document de référence
À partir de maintenant, si on travaille sur eREA ensemble, je considérerai cette architecture comme la base fonctionnelle du projet :
eREA Client + eREA Pro + eREA Admin + Flutter/Dart + Supabase + géolocalisation + KYC + Booking Engine + Payment Engine + Commission Engine + Trust & Safety + charte jaune/noir.
La prochaine étape de développement devrait être la spécification technique réelle de la base Supabase : tables, colonnes, relations, enums, RLS policies, Storage buckets, triggers, Edge Functions et flux de réservation. C'est ce qui permettra ensuite de passer proprement du cahier des charges au code Flutter.

