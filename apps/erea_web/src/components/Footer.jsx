import React from 'react';
import { Link } from 'react-router-dom';

const PLATFORM_LINKS = [
  ['Prestations', '#services'],
  ['Fonctionnement', '#comment-ca-marche'],
  ['Devenir artisan Pro', '#devenir-pro'],
  ['Espace Pro sécurisé', '/espace-pro'],
];

const LEGAL_LINKS = [
  ['Conditions Générales (CGU)', '/cgu'],
  ['Politique de Confidentialité', '/confidentialite'],
  ['Suppression de compte', '/delete-account'],
  ['Mentions Légales', '/mentions-legales'],
  ['Contact & Support', '/contact'],
];

export default function Footer() {
  const year = new Date().getFullYear();

  return (
    <footer className="bg-erea-onyx text-white/55">
      <div className="shell pb-8 pt-14">
        <div className="grid grid-cols-1 gap-10 border-b border-white/10 pb-12 sm:grid-cols-2 md:grid-cols-12">
          {/* Identité de marque */}
          <div className="sm:col-span-2 md:col-span-5">
            <Link to="/" aria-label="eREA — Accueil">
              <img
                src="/logo_dark.png"
                alt="eREA — Votre style, en un clic."
                className="h-11 w-auto object-contain"
              />
            </Link>
            <p className="mt-5 max-w-sm text-[0.8125rem] leading-relaxed text-white/70">
              eREA prépare un service de mise en relation pour des soins de beauté à domicile
              ou en salon à Kinshasa. Les réservations ne sont pas encore ouvertes.
            </p>
            <p className="mt-3 text-[11px] leading-relaxed text-white/40">
              Les professionnels seront vérifiés avant l’ouverture. Objectif de couverture :
              les 24 communes de Kinshasa.
            </p>
          </div>

          {/* Navigation plateforme */}
          <nav aria-label="Navigation de la plateforme" className="md:col-span-3">
            <h2 className="text-[10px] font-semibold uppercase tracking-caps text-white/35">
              Plateforme
            </h2>
            <ul className="mt-4 space-y-2.5 text-[0.8125rem]">
              {PLATFORM_LINKS.map(([label, href]) => (
                <li key={href}>
                  <Link
                    to={href.startsWith('/') ? href : `/${href}`}
                    className="text-white/65 transition-colors hover:text-white"
                  >
                    {label}
                  </Link>
                </li>
              ))}
              <li className="pt-2 text-[11px] text-white/35">
                Kinshasa, RDC
              </li>
            </ul>
          </nav>

          {/* Cadre légal & conformité */}
          <nav aria-label="Cadre légal et conformité" className="md:col-span-4">
            <h2 className="text-[10px] font-semibold uppercase tracking-caps text-erea-yellow">
              Cadre Légal & Sécurité
            </h2>
            <ul className="mt-4 space-y-2.5 text-[0.8125rem]">
              {LEGAL_LINKS.map(([label, href]) => (
                <li key={href}>
                  <Link
                    to={href}
                    className="text-white/75 transition-colors hover:text-white hover:underline hover:decoration-erea-yellow hover:underline-offset-4"
                  >
                    {label}
                  </Link>
                </li>
              ))}
            </ul>
          </nav>
        </div>

        {/* Barre inférieure de copyright et accès direct */}
        <div className="flex flex-col gap-4 pt-6 text-[11px] text-white/40 sm:flex-row sm:items-center sm:justify-between">
          <p>© {year} eREA SARL. Tous droits réservés.</p>

          <div className="flex flex-wrap items-center gap-x-5 gap-y-2 text-[11px]">
            <Link to="/cgu" className="transition-colors hover:text-white">
              CGU
            </Link>
            <span className="text-white/20">·</span>
            <Link to="/confidentialite" className="transition-colors hover:text-white">
              Confidentialité
            </Link>
            <span className="text-white/20">·</span>
            <Link to="/mentions-legales" className="transition-colors hover:text-white">
              Mentions Légales
            </Link>
            <span className="text-white/20">·</span>
            <Link to="/contact" className="transition-colors hover:text-white">
              Contact
            </Link>
          </div>

          <p className="font-display text-[10px] font-semibold uppercase tracking-[0.22em] text-erea-yellow/80">
            Votre style, en un clic.
          </p>
        </div>
      </div>
    </footer>
  );
}
