import React from 'react';
import { Link } from 'react-router-dom';

const COLUMNS = [
  {
    title: 'Prestations',
    links: [
      ['Coiffure & tresses', '/#services'],
      ['Barbier & dégradés', '/#services'],
      ['Manucure & onglerie', '/#services'],
      ['Maquillage professionnel', '/#services'],
      ['Massages & soins', '/#services'],
      ['Couverture 24 communes', '/#couverture'],
    ],
  },
  {
    title: 'Professionnels',
    links: [
      ['Devenir prestataire', '/#devenir-pro'],
      ['Commission & wallet', '/#devenir-pro'],
      ['Vérification KYC', '/#faq'],
      ['Application eREA Pro', '/#telecharger'],
      ['Aide prestataire', '/#faq'],
    ],
  },
  {
    title: 'Plateforme',
    links: [
      ['Conditions générales', '/cgu'],
      ['Confidentialité', '/confidentialite'],
      ['Mentions légales', '/mentions-legales'],
      ['Assistance & litiges', '/contact'],
    ],
  },
];

export default function Footer() {
  const year = new Date().getFullYear();

  return (
    <footer className="bg-erea-onyx text-white/60">
      <div className="shell pb-10 pt-16 lg:pt-20">
        <div className="grid grid-cols-1 gap-12 border-b border-white/10 pb-12 lg:grid-cols-12">
          <div className="lg:col-span-4">
            <Link to="/" aria-label="eREA — Accueil">
              <img
                src="/logo_dark.png"
                alt="eREA — Votre style, en un clic."
                className="h-12 w-auto object-contain"
              />
            </Link>
            <p className="mt-6 max-w-sm text-[0.8125rem] leading-relaxed text-white/55">
              eREA est la plateforme de réservation de soins de beauté et de
              bien-être à Kinshasa : coiffeurs, barbiers, maquilleuses et
              esthéticiennes vérifiés, à domicile ou en salon.
            </p>
            <p className="mt-7 text-xs leading-relaxed text-white/50">
              Prévisualisation du site. Les coordonnées et les liens vers les applications seront publiés après vérification.
            </p>
          </div>

          <div className="grid grid-cols-2 gap-8 sm:grid-cols-3 lg:col-span-8">
            {COLUMNS.map((column) => (
              <nav key={column.title} aria-label={column.title}>
                <h2 className="text-[10px] font-semibold uppercase tracking-[0.16em] text-white/40">
                  {column.title}
                </h2>
                <ul className="mt-4 space-y-2.5 text-[0.8125rem]">
                  {column.links.map(([label, href]) => (
                    <li key={label}>
                      <Link
                        to={href}
                        className="text-white/65 transition-colors hover:text-white"
                      >
                        {label}
                      </Link>
                    </li>
                  ))}
                </ul>
              </nav>
            ))}
          </div>
        </div>

        <div className="flex flex-col gap-4 pt-6 text-[11px] text-white/35 sm:flex-row sm:items-center sm:justify-between">
          <p>
            © {year} eREA · Prévisualisation
          </p>
          <p className="font-display text-[10px] font-semibold uppercase tracking-[0.22em] text-white/40">
            Votre style, en un clic.
          </p>
        </div>
      </div>
    </footer>
  );
}
