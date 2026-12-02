import React from 'react';
import { ArrowUpRight, ShieldCheck } from 'lucide-react';
import { Link } from 'react-router-dom';
import LegalLayout from '../components/LegalLayout';

const DATA_RIGHTS_WHATSAPP = `https://wa.me/243817947605?text=${encodeURIComponent(
  'Bonjour eREA, je souhaite exercer mes droits sur mes données personnelles.'
)}`;

const SECTIONS = [
  {
    id: 'engagement',
    title: 'Engagement de confidentialité',
    content: (
      <p>
        Chez <strong>eREA</strong>, la protection de vos données personnelles et de votre
        vie privée est une priorité absolue. Nous mettons en œuvre les normes
        technologiques les plus exigeantes afin de garantir que vos informations restent
        strictement confidentielles et protégées contre tout accès non autorisé.
      </p>
    ),
  },
  {
    id: 'donnees',
    title: 'Données collectées',
    content: (
      <>
        <p>
          Nous collectons uniquement les données strictement nécessaires au bon déroulement
          des prestations :
        </p>
        <ul>
          <li>
            <strong>Données de profil :</strong> nom complet, numéro de téléphone (utilisé
            pour l’authentification OTP et les notifications de course), photo de profil
            optionnelle.
          </li>
          <li>
            <strong>Données de géolocalisation :</strong> localisation approximative pour
            vous proposer les artisans les plus proches dans les 24 communes de Kinshasa.
          </li>
          <li>
            <strong>Données transactionnelles :</strong> détails des réservations, dates,
            montants et statut du règlement des commandes (en espèces au professionnel),
            ainsi que le statut des recharges Mobile Money du wallet Pro. Nous ne stockons
            aucun code secret USSD ou mot de passe de compte bancaire.
          </li>
          <li>
            <strong>Dossier KYC pour les professionnels :</strong> copie de la pièce
            admise par eREA (recto et verso) et selfie de vérification. Le dossier est
            consulté par les administrateurs habilités pendant la validation.
          </li>
        </ul>
      </>
    ),
  },
  {
    id: 'geolocalisation',
    title: 'Protection spécifique de la géolocalisation',
    content: (
      <>
        <p>
          La position d’un client est une donnée sensible. Elle est traitée avec un
          dispositif de floutage à trois niveaux :
        </p>
        <div className="my-5 rounded-xl border border-amber-200 bg-amber-50 p-4 text-[0.8125rem] leading-relaxed text-amber-950">
          <strong className="block text-amber-950">Système de floutage intelligent</strong>
          Lorsqu’une demande de soin est diffusée auprès des artisans à proximité, l’adresse
          exacte et le numéro de téléphone du client sont masqués. L’artisan ne voit qu’un
          rayon indicatif de zone (ex. Gombe / Batetela). Les coordonnées précises ne sont
          révélées qu’une fois la course formellement acceptée par le pro.
        </div>
        <ul>
          <li>
            <strong>Avant acceptation :</strong> seuls la commune, un repère de zone et la
            distance approximative sont transmis.
          </li>
          <li>
            <strong>Pendant la prestation :</strong> la position sert au suivi du trajet et
            cesse d’être actualisée à la clôture de la commande.
          </li>
          <li>
            <strong>Après la prestation :</strong> l’historique de position est conservé pour
            la gestion des litiges, avec un accès restreint et journalisé.
          </li>
        </ul>
      </>
    ),
  },
  {
    id: 'securite',
    title: 'Sécurité et chiffrement des données',
    content: (
      <>
        <p>
          Toutes les communications entre vos applications eREA et nos serveurs sont
          chiffrées de bout en bout selon le protocole <strong>TLS 1.3 / HTTPS</strong>.
        </p>
        <p>
          Les bases de données sont hébergées sur une infrastructure certifiée ISO 27001 et
          SOC 2, avec application de politiques strictes de sécurité au niveau des lignes de
          données (<strong>Row Level Security</strong>). Aucun tiers non habilité ne peut
          accéder à vos informations.
        </p>
      </>
    ),
  },
  {
    id: 'droits',
    title: 'Vos droits et suppression de compte',
    content: (
      <>
        <p>
          Vous pouvez demander l’accès à vos données, leur rectification et la désactivation
          de votre compte depuis l’application ou contacter le support eREA sur{' '}
          <a href={DATA_RIGHTS_WHATSAPP} target="_blank" rel="noopener noreferrer">WhatsApp au +243 817 947 605</a>.
          Pour demander la suppression de votre compte sans vous connecter, utilisez également
          notre page Web dédiée. La demande bloque l’accès au compte et remplace ou efface certains éléments du
          profil, comme le nom affiché, le téléphone et la photo. L’adresse e-mail de
          connexion et l’enregistrement technique du compte restent conservés dans le
          fonctionnement actuel du service.
        </p>
        <p>
          Les dossiers associés aux commandes, règlements en espèces, recharges et wallet
          Pro, vérifications KYC, réclamations et litiges peuvent être conservés pour la
          traçabilité, la sécurité et les obligations applicables. Une commande en cours
          doit être terminée ou annulée et le solde du wallet Pro régularisé avant la
          demande dans l’application. La désactivation ne signifie donc pas l’effacement
          immédiat de toutes les données.
        </p>
        <p className="mt-5">
          Vous pouvez aussi{' '}
          <Link to="/delete-account" className="font-semibold text-erea-ink underline decoration-erea-yellow decoration-2 underline-offset-4">
            demander la suppression de votre compte depuis le Web
          </Link>
          , sans vous connecter à l’application. La page explique les étapes et les
          éventuelles données conservées.
        </p>
        <Link
          to="/delete-account"
          className="btn btn-primary btn-sm mt-5"
        >
          Demander la suppression du compte
          <ArrowUpRight className="h-4 w-4" aria-hidden="true" />
        </Link>
      </>
    ),
  },
  {
    id: 'conservation',
    title: 'Durée de conservation',
    content: (
      <p>
        Les données de profil sont conservées pendant l’utilisation du compte. Après sa
        désactivation, les données de compte, de commande, de paiement, de wallet, de KYC
        et de litige sont conservées selon leur nature, leur utilité pour la traçabilité et
        les obligations applicables, puis supprimées ou anonymisées lorsqu’elles ne sont
        plus nécessaires. La durée peut donc varier selon la catégorie de données.
      </p>
    ),
  },
  {
    id: 'traceurs',
    title: 'Cookies et traceurs',
    content: (
      <>
        <p>
          La plateforme eREA n’utilise aucun cookie publicitaire tiers, ni traceur de profilage
          commercial intrusif.
        </p>
        <p>
          Seuls des identifiants techniques et jetons de session sécurisés sont stockés localement
          afin d’assurer l’authentification de l’utilisateur, la fluidité de la navigation et
          la mémorisation de ses préférences d’affichage.
        </p>
      </>
    ),
  },
];

export default function PrivacyPage() {
  return (
    <LegalLayout
      eyebrow="Protection des données"
      title="Politique de confidentialité"
      intro="Quelles données eREA collecte, pourquoi, combien de temps, et comment exercer vos droits sur la plateforme et les applications mobiles."
      updated="17 novembre 2026"
      version="2.1"
      readingMinutes={6}
      Icon={ShieldCheck}
      sections={SECTIONS}
      highlight={
        <div className="grid gap-4 rounded-xl border border-erea-line bg-erea-paper p-5 sm:grid-cols-3 sm:p-6">
          {[
            ['Minimisation', 'Seules les données utiles à la prestation sont demandées.'],
            ['Floutage GPS', 'Position et téléphone masqués avant acceptation.'],
            [
              'Désactivation du compte',
              'Depuis l’app ou le Web; certains dossiers restent conservés selon leur nature.',
            ],
          ].map(([term, detail]) => (
            <div key={term}>
              <p className="font-display text-[0.8125rem] font-bold text-erea-ink">{term}</p>
              <p className="mt-1 text-xs leading-relaxed text-erea-muted">{detail}</p>
            </div>
          ))}
        </div>
      }
      contactNote="Demandes relatives aux données personnelles : WhatsApp +243 817 947 605."
    />
  );
}
