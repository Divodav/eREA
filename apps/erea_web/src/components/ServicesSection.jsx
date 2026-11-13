import React, { useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { ArrowUpRight, Clock3, Home, Store } from 'lucide-react';
import { SERVICES_CATEGORIES, FEATURED_SERVICES } from '../data/servicesData';
import { Reveal, SectionHeading } from './ui';


export default function ServicesSection() {
  const [category, setCategory] = useState('all');
  const [currency, setCurrency] = useState('CDF');

  const services = useMemo(
    () =>
      category === 'all'
        ? FEATURED_SERVICES
        : FEATURED_SERVICES.filter((service) => service.category === category),
    [category]
  );

  return (
    <section id="services" className="border-b border-erea-line bg-white py-20 lg:py-28">
      <div className="shell">
        <SectionHeading
          eyebrow="Catalogue · Kinshasa"
          title="Les prestations les plus demandées"
          lead="Des tarifs affichés, un artisan choisi par proximité, aucune surprise au moment de payer. À domicile ou dans un salon partenaire."
          aside={
            <div>
              <p className="mb-2 text-[10px] font-semibold uppercase tracking-[0.14em] text-erea-muted">
                Afficher les tarifs en
              </p>
              <div
                role="group"
                aria-label="Devise d'affichage"
                className="inline-flex rounded-xl border border-erea-line bg-erea-paper p-1"
              >
                {[
                  ['CDF', 'Franc congolais'],
                  ['USD', 'Dollar'],
                ].map(([code, label]) => (
                  <button
                    key={code}
                    type="button"
                    onClick={() => setCurrency(code)}
                    aria-pressed={currency === code}
                    className={`rounded-lg px-4 py-2 text-xs font-semibold transition ${
                      currency === code
                        ? 'bg-erea-ink text-white'
                        : 'text-erea-muted hover:text-erea-ink'
                    }`}
                  >
                    {code}
                    <span className="sr-only"> — {label}</span>
                  </button>
                ))}
              </div>
            </div>
          }
        />

        <div className="mt-12 flex items-center gap-1 overflow-x-auto border-b border-erea-line pb-0 no-scrollbar">
          {SERVICES_CATEGORIES.map((item) => (
            <button
              key={item.id}
              type="button"
              onClick={() => setCategory(item.id)}
              aria-pressed={category === item.id}
              className={`relative shrink-0 px-4 py-3 text-[0.8125rem] font-semibold transition-colors ${
                category === item.id ? 'text-erea-ink' : 'text-erea-muted hover:text-erea-ink'
              }`}
            >
              {item.label}
              <span
                className={`absolute inset-x-3 bottom-0 h-[2px] origin-left transition-transform duration-300 ease-cubic ${
                  category === item.id ? 'scale-x-100 bg-erea-ink' : 'scale-x-0 bg-transparent'
                }`}
              />
            </button>
          ))}
        </div>

        <div className="mt-10 grid grid-cols-1 gap-5 sm:grid-cols-2 lg:grid-cols-3">
          {services.map((service, index) => {
            const position = FEATURED_SERVICES.findIndex((item) => item.id === service.id);
            return (
              <Reveal key={service.id} delay={(index % 3) * 70} className="h-full">
                <article className="group flex h-full flex-col rounded-[1.25rem] border border-erea-line bg-white p-6 transition duration-300 ease-cubic hover:-translate-y-0.5 hover:border-erea-ink/25 hover:shadow-lift">
                  <div className="flex items-start justify-between gap-4">
                    <span className="font-mono text-[10px] uppercase tracking-[0.16em] text-erea-muted">
                      {String(position + 1).padStart(2, '0')} · {service.tag}
                    </span>
                    <span className="inline-flex items-center gap-1.5 text-[11px] font-medium text-erea-muted">
                      <Clock3 className="h-3.5 w-3.5" aria-hidden="true" />
                      {service.duration}
                    </span>
                  </div>

                  <h3 className="mt-5 font-display text-lg font-bold leading-snug text-erea-ink">
                    {service.title}
                  </h3>
                  <p className="mt-2 text-[0.8125rem] leading-relaxed text-erea-muted">
                    {service.description}
                  </p>

                  <div className="mt-4 flex flex-wrap items-center gap-x-4 gap-y-1 text-[11px] font-medium text-erea-muted">
                    {service.modalities.includes('Domicile') ? (
                      <span className="inline-flex items-center gap-1.5">
                        <Home className="h-3.5 w-3.5 text-erea-ink" aria-hidden="true" />
                        À domicile
                      </span>
                    ) : null}
                    {service.modalities.includes('En Salon') ? (
                      <span className="inline-flex items-center gap-1.5">
                        <Store className="h-3.5 w-3.5 text-erea-ink" aria-hidden="true" />
                        En salon
                      </span>
                    ) : null}
                  </div>

                  <div className="mt-auto flex items-end justify-between gap-4 border-t border-erea-line pt-5">
                    <div>
                      <p className="text-[10px] uppercase tracking-[0.14em] text-erea-muted">
                        À partir de
                      </p>
                      <p className="tnum mt-1 font-display text-[1.375rem] font-extrabold leading-none text-erea-ink">
                        {currency === 'CDF'
                          ? `${service.priceCdf.toLocaleString('fr-FR')} FC`
                          : `${service.priceUsd.toFixed(2)} $`}
                      </p>
                    </div>
                    <Link
                      to="/contact"
                      aria-label={`En savoir plus sur ${service.title}`}
                      className="inline-flex h-11 w-11 items-center justify-center rounded-xl border border-erea-line text-erea-ink transition duration-200 group-hover:border-erea-ink group-hover:bg-erea-ink group-hover:text-white"
                    >
                      <ArrowUpRight className="h-4 w-4" aria-hidden="true" />
                    </Link>
                  </div>
                </article>
              </Reveal>
            );
          })}
        </div>

        <p className="mt-8 text-xs text-erea-muted">
          Prix indicatifs pour un artisan de niveau confirmé. Le tarif final inclut
          le déplacement et la majoration de nuit ; il est verrouillé avant la
          confirmation de la commande.
        </p>
      </div>
    </section>
  );
}
