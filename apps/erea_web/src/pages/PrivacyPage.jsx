import React from 'react';
import { ShieldCheck } from 'lucide-react';
import LegalLayout from '../components/LegalLayout';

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
            montants, statut des paiements (Cash ou Mobile Money). Nous ne stockons aucun
            code secret USSD ou mot de passe de compte bancaire.
          </li>
          <li>
            <strong>Dossier KYC pour les professionnels :</strong> copie de la pièce
            d’identité, selfie de vérification et adresse physique du salon le cas échéant.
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
          Vous pouvez demander l’accès à vos données, leur rectification et la suppression
          de votre compte. Les données nécessaires à nos obligations comptables et à la
          résolution des litiges peuvent être conservées pendant la durée légalement
          requise.
        </p>
        <p>
          Vous pouvez demander la suppression de votre compte dans les paramètres de
          l’application mobile eREA ou en écrivant à notre délégué à la protection des
          données à l’adresse : <strong>privacy@erea-app.com</strong>. Votre profil est
          anonymisé et vos identifiants de connexion sont supprimés lorsque la demande est
          finalisée.
        </p>
      </>
    ),
  },
  {
    id: 'conservation',
    title: 'Durée de conservation',
    content: (
      <p>
        Les données de compte sont conservées tant que votre compte reste actif. Les
        historiques de factures et transactions financières sont archivés pour une durée de
        5 ans conformément aux obligations comptables et fiscales de la RDC.
      </p>
    ),
  },
];

export default function PrivacyPage() {
  return (
    <LegalLayout
      eyebrow="Protection des données"
      title="Politique de confidentialité"
      intro="Quelles données eREA collecte, pourquoi, combien de temps, et comment exercer vos droits sur la plateforme et les applications mobiles."
      updated="1er octobre 2026"
      version="2.0"
      readingMinutes={6}
      Icon={ShieldCheck}
      sections={SECTIONS}
      highlight={
        <div className="grid gap-4 rounded-xl border border-erea-line bg-erea-paper p-5 sm:grid-cols-3 sm:p-6">
          {[
            ['Minimisation', 'Seules les données utiles à la prestation sont demandées.'],
            ['Floutage GPS', 'Position et téléphone masqués avant acceptation.'],
            ['Droit à l’effacement', 'Suppression depuis l’app ou par email à privacy@erea-app.com.'],
          ].map(([term, detail]) => (
            <div key={term}>
              <p className="font-display text-[0.8125rem] font-bold text-erea-ink">{term}</p>
              <p className="mt-1 text-xs leading-relaxed text-erea-muted">{detail}</p>
            </div>
          ))}
        </div>
      }
      contactNote="Délégué à la protection des données : privacy@erea-app.com — réponse sous 30 jours."
    />
  );
}
