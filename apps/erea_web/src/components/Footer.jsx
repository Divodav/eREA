import React from 'react';
import { Link } from 'react-router-dom';

const LINKS = [
  ['Prestations', '#services'],
  ['Fonctionnement', '#comment-ca-marche'],
  ['Devenir artisan', '#devenir-pro'],
];

export default function Footer() {
  const year = new Date().getFullYear();

  return (
    <footer className="bg-erea-onyx text-white/55">
      <div className="shell pb-8 pt-14">
        <div className="grid grid-cols-1 gap-10 border-b border-white/10 pb-10 md:grid-cols-12">
          <div className="md:col-span-7">
            <Link to="/" aria-label="eREA — Accueil">
              <img
                src="/logo_dark.png"
                alt="eREA — Votre style, en un clic."
                className="h-11 w-auto object-contain"
              />
            </Link>
            <p className="mt-6 max-w-xs text-[0.8125rem] leading-relaxed">
              La beauté à domicile ou en salon, à Kinshasa.
            </p>
            <p className="mt-3 text-[11px] leading-relaxed text-white/35">
              Site vitrine en préparation. L’application et les coordonnées publiques
              seront publiées au lancement.
            </p>
          </div>

          <nav aria-label="Navigation de pied de page" className="md:col-span-5">
            <h2 className="text-[10px] font-semibold uppercase tracking-caps text-white/35">
              Découvrir
            </h2>
            <ul className="mt-4 space-y-2.5 text-[0.8125rem]">
              {LINKS.map(([label, href]) => (
                <li key={href}>
                  <Link to={`/${href}`} className="text-white/65 transition-colors hover:text-white">
                    {label}
                  </Link>
                </li>
              ))}
              <li className="pt-1 text-[11px] text-white/35">
                Kinshasa, République démocratique du Congo.
              </li>
            </ul>
          </nav>
        </div>

        <div className="flex flex-col gap-3 pt-6 text-[11px] text-white/35 sm:flex-row sm:items-center sm:justify-between">
          <p>© {year} eREA SARL · RCCM CD/KIN/RCCM/24-B-01429</p>
          <p className="font-display text-[10px] font-semibold uppercase tracking-[0.22em] text-white/40">
            Votre style, en un clic.
          </p>
        </div>
      </div>
    </footer>
  );
}
