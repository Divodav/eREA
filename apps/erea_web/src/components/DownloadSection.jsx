import React from 'react';
import { ArrowRight, Check, Download, Smartphone } from 'lucide-react';
import { Reveal, SectionHeading } from './ui';

const APPS = [
  {
    id: 'client',
    audience: 'Pour les clients',
    name: 'eREA Client',
    description:
      'Réservez en trois gestes, suivez l’artisan sur la carte et retrouvez tous vos reçus au même endroit.',
    points: [
      'Catalogue complet des artisans vérifiés',
      'Suivi du trajet et notifications de statut',
      'Historique des prestations et des paiements',
    ],
    cta: { label: 'Publication à venir', variant: 'primary' },
    meta: 'Android et iOS',
    dark: false,
  },
  {
    id: 'pro',
    audience: 'Pour les artisans',
    name: 'eREA Pro',
    description:
      'Pilotez votre disponibilité, acceptez les demandes proches et suivez votre wallet CDF/USD.',
    points: [
      'Mode Live et agenda maîtrisés',
      'Commission de 20 % débitée du wallet',
      'Recharges Mobile Money et justificatifs',
    ],
    cta: { label: 'Publication à venir', variant: 'light' },
    meta: 'Android et iOS',
    dark: true,
  },
];

export default function DownloadSection() {
  return (
    <section id="telecharger" className="border-b border-erea-line bg-white py-20 lg:py-28">
      <div className="shell">
        <SectionHeading
          eyebrow="Applications mobiles"
          title="Emportez eREA partout avec vous"
          lead="Découvrez eREA Client et eREA Pro. Les liens de téléchargement seront ajoutés après leur publication sur les stores."
          aside={
            <p className="inline-flex items-center gap-2 rounded-full border border-erea-line px-4 py-2 text-[11px] font-semibold text-erea-muted">
              <Smartphone className="h-3.5 w-3.5" aria-hidden="true" />
              Publication en préparation
            </p>
          }
        />

        <div className="mt-12 grid grid-cols-1 gap-6 lg:grid-cols-2">
          {APPS.map((app, index) => (
            <Reveal key={app.id} delay={index * 90} className="h-full">
              <article
                className={`flex h-full flex-col rounded-[1.5rem] border p-7 ${
                  app.dark
                    ? 'border-erea-lineDark bg-erea-onyx text-white'
                    : 'border-erea-line bg-erea-paper text-erea-body'
                }`}
              >
                <div className="flex items-start justify-between gap-4">
                  <div className="flex items-center gap-3">
                    <span className="grid h-12 w-12 place-items-center overflow-hidden rounded-xl border border-black/5 bg-erea-yellow">
                      <img
                        src="/favicon.png"
                        alt=""
                        className="h-12 w-12 object-cover"
                        loading="lazy"
                      />
                    </span>
                    <div>
                      <p
                        className={`text-[10px] font-semibold uppercase tracking-[0.14em] ${
                          app.dark ? 'text-erea-yellow' : 'text-erea-muted'
                        }`}
                      >
                        {app.audience}
                      </p>
                      <h3
                        className={`mt-0.5 font-display text-xl font-bold ${
                          app.dark ? 'text-white' : 'text-erea-ink'
                        }`}
                      >
                        {app.name}
                      </h3>
                    </div>
                  </div>
                  <span
                    className={`rounded-full border px-2.5 py-1 text-[10px] font-semibold uppercase tracking-wide ${
                      app.dark
                        ? 'border-white/15 text-white/60'
                        : 'border-erea-line text-erea-muted'
                    }`}
                  >
                    {app.meta}
                  </span>
                </div>

                <p
                  className={`mt-6 text-[0.9375rem] leading-relaxed ${
                    app.dark ? 'text-white/65' : 'text-erea-muted'
                  }`}
                >
                  {app.description}
                </p>

                <ul className="mt-6 space-y-2.5">
                  {app.points.map((point) => (
                    <li key={point} className="flex items-start gap-2.5 text-[0.8125rem]">
                      <Check
                        className={`mt-0.5 h-4 w-4 shrink-0 ${
                          app.dark ? 'text-erea-yellow' : 'text-erea-ink'
                        }`}
                        aria-hidden="true"
                      />
                      <span className={app.dark ? 'text-white/75' : 'text-erea-body'}>{point}</span>
                    </li>
                  ))}
                </ul>

                <div className="mt-auto flex flex-col gap-3 pt-8 sm:flex-row">
                  <button
                    type="button"
                    disabled
                    className={`btn cursor-not-allowed opacity-70 ${
                      app.cta.variant === 'primary'
                        ? 'btn-primary'
                        : 'bg-white text-erea-ink hover:bg-white/90'
                    }`}
                  >
                    <Download className="h-4 w-4" aria-hidden="true" />
                    {app.cta.label}
                  </button>
                  <a
                    href="#faq"
                    className={`btn ${app.dark ? 'btn-ghost-dark' : 'btn-outline'}`}
                  >
                    Questions fréquentes
                    <ArrowRight className="h-4 w-4" aria-hidden="true" />
                  </a>
                </div>
              </article>
            </Reveal>
          ))}
        </div>
      </div>
    </section>
  );
}
