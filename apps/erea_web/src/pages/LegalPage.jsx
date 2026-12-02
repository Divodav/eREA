import React from 'react';
import { Building2 } from 'lucide-react';
import LegalLayout from '../components/LegalLayout';

const DATA_RIGHTS_WHATSAPP = `https://wa.me/243817947605?text=${encodeURIComponent(
  'Bonjour eREA, je souhaite exercer mes droits sur mes données personnelles.'
)}`;

const IDENTITY = [
  ['Dénomination sociale', 'eREA SARL'],
  ['Forme juridique', 'Société à responsabilité limitée'],
  [
    'Siège social',
    'Immeuble Crown Tower, Boulevard du 30 Juin, Gombe, Kinshasa, RDC',
  ],
  ['RCCM', 'CD/KIN/RCCM/24-B-01429'],
  ['Identification nationale', '01-G4700-N88129Q'],
  ['Numéro impôt (NIF)', 'A2418934L'],
  ['Email', 'contact@erea-app.com'],
  ['Téléphone / WhatsApp', '+243 817 947 605'],
];

const SECTIONS = [
  {
    id: 'editeur',
    title: 'Éditeur de la plateforme',
    content: (
      <>
        <p>Le site web et les applications mobiles eREA sont édités par :</p>
        <dl className="my-5 divide-y divide-erea-line overflow-hidden rounded-xl border border-erea-line">
          {IDENTITY.map(([label, value]) => (
            <div
              key={label}
              className="grid gap-1 px-4 py-3 sm:grid-cols-[minmax(0,190px),1fr] sm:gap-4"
            >
              <dt className="text-[11px] font-semibold uppercase tracking-[0.08em] text-erea-muted">
                {label}
              </dt>
              <dd className="text-[0.8125rem] font-medium text-erea-ink">{value}</dd>
            </div>
          ))}
        </dl>
      </>
    ),
  },
  {
    id: 'publication',
    title: 'Directeur de la publication',
    content: (
      <p>
        Le directeur de la publication de la plateforme eREA est le représentant légal de la
        société eREA SARL.
      </p>
    ),
  },
  {
    id: 'hebergement',
    title: 'Hébergement et infrastructure technique',
    content: (
      <>
        <p>
          Les applications eREA s’appuient sur une infrastructure internationale hautement
          sécurisée :
        </p>
        <ul>
          <li>
            <strong>Hébergement frontend & web :</strong> plateforme cloud edge mondiale avec
            réseau CDN sécurisé.
          </li>
          <li>
            <strong>Backend et base de données :</strong> Supabase Inc. (PostgreSQL managé
            avec chiffrement AES-256 au repos, certificats TLS).
          </li>
          <li>
            <strong>Passerelle FinTech :</strong> système sécurisé de réconciliation bancaire
            et Mobile Money connecté aux opérateurs télécoms de la RDC.
          </li>
        </ul>
      </>
    ),
  },
  {
    id: 'propriete',
    title: 'Propriété intellectuelle',
    content: (
      <>
        <p>
          L’ensemble des éléments graphiques, marques, logos, visuels, maquettes logicielles
          et codes sources constitutifs de la plateforme eREA sont la propriété exclusive
          d’eREA SARL et sont protégés au titre des dispositions du droit de la propriété
          intellectuelle de l’OAPI et des conventions internationales.
        </p>
        <p>
          Toute reproduction, imitation, extraction ou utilisation non autorisée des
          composants d’eREA sans accord écrit préalable fera l’objet de poursuites
          judiciaires immédiates.
        </p>
      </>
    ),
  },
  {
    id: 'donnees-personnelles',
    title: 'Données personnelles et cadre légal RDC',
    content: (
      <>
        <p>
          Le traitement des données à caractère personnel sur la plateforme eREA est effectué
          conformément aux dispositions de la <strong>Loi n° 20/017 du 25 novembre 2020</strong>{' '}
          relative aux télécommunications et aux technologies de l’information et de la
          communication en République Démocratique du Congo.
        </p>
        <p>
          Pour toute question relative à l’exercice de vos droits d’accès, de rectification,
          d’opposition ou de suppression de vos données, vous pouvez consulter notre{' '}
          <a href="/confidentialite">politique de confidentialité</a> ou adresser votre demande au
          support eREA sur{' '}
          <a href={DATA_RIGHTS_WHATSAPP} target="_blank" rel="noopener noreferrer">WhatsApp au +243 817 947 605</a>.
        </p>
      </>
    ),
  },
];

export default function LegalPage() {
  return (
    <LegalLayout
      eyebrow="Informations légales"
      title="Mentions légales"
      intro="Identification de la société éditrice, responsabilités éditoriales et informations d’hébergement de la plateforme eREA."
      updated="1er octobre 2026"
      version="1.2"
      readingMinutes={4}
      Icon={Building2}
      sections={SECTIONS}
      highlight={
        <div className="flex flex-col gap-4 rounded-xl border border-erea-line bg-erea-paper p-5 sm:flex-row sm:items-center sm:justify-between sm:p-6">
          <div>
            <p className="text-[10px] font-semibold uppercase tracking-[0.16em] text-erea-muted">
              Société éditrice
            </p>
            <p className="mt-2 font-display text-lg font-bold text-erea-ink">eREA SARL</p>
            <p className="mt-1 text-xs text-erea-muted">
              RCCM CD/KIN/RCCM/24-B-01429 · Kinshasa, RDC
            </p>
          </div>
          <a
            href="mailto:contact@erea-app.com"
            className="inline-flex w-fit items-center gap-2 rounded-xl border border-erea-line bg-white px-4 py-2.5 text-xs font-semibold text-erea-ink transition-colors hover:border-erea-ink/40"
          >
            contact@erea-app.com
          </a>
        </div>
      }
      contactNote="Pour toute demande légale : contact@erea-app.com, objet « Mentions légales »."
    />
  );
}
