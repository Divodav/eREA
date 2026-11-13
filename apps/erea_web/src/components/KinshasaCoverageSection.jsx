import React from 'react';
import { ArrowRight, Clock3, MapPin, ShieldAlert, Users } from 'lucide-react';
import { Link } from 'react-router-dom';
import { KINSHASA_COMMUNES, PAYMENT_METHODS } from '../data/communesData';
import { Reveal, SectionHeading } from './ui';

export default function KinshasaCoverageSection() {
  return (
    <section id="couverture" className="border-b border-erea-line bg-white py-20 lg:py-28">
      <div className="shell">
        <SectionHeading
          eyebrow="Couverture géographique"
          title="Toute Kinshasa, commune par commune"
          lead="Les artisans sont affectés par proximité réelle, pas par ordre d’inscription. Voici les communes ouvertes en priorité, avec leur délai d’accès moyen."
          aside={
            <div className="flex items-end gap-3 rounded-2xl border border-erea-line bg-erea-paper px-5 py-4">
              <span className="font-display text-4xl font-extrabold leading-none text-erea-ink">
                24
              </span>
              <span className="pb-0.5 text-[11px] font-semibold uppercase tracking-[0.12em] text-erea-muted">
                communes
                <br />
                de Kinshasa
              </span>
            </div>
          }
        />

        <div className="mt-12 grid grid-cols-1 gap-px overflow-hidden rounded-2xl border border-erea-line bg-erea-line sm:grid-cols-2 lg:grid-cols-4">
          {KINSHASA_COMMUNES.map((commune) => (
            <div
              key={commune.name}
              className="group bg-white p-5 transition-colors duration-300 hover:bg-erea-paper"
            >
              <div className="flex items-start justify-between gap-3">
                <div>
                  <p className="text-[10px] font-semibold uppercase tracking-[0.14em] text-erea-muted">
                    {commune.zone}
                  </p>
                  <h3 className="mt-1 font-display text-lg font-bold text-erea-ink">
                    {commune.name}
                  </h3>
                </div>
                <span className="mt-1 inline-flex items-center gap-1.5 text-[10px] font-semibold uppercase tracking-wide text-emerald-700">
                  <span className="h-1.5 w-1.5 rounded-full bg-emerald-500" />
                  actif
                </span>
              </div>
              <div className="mt-5 flex items-center justify-between border-t border-erea-line pt-3 text-[11px] text-erea-muted">
                <span className="inline-flex items-center gap-1.5">
                  <Users className="h-3.5 w-3.5" aria-hidden="true" />
                  <strong className="font-semibold text-erea-ink">{commune.activePros}</strong>
                  &nbsp;pros
                </span>
                <span className="inline-flex items-center gap-1.5">
                  <Clock3 className="h-3.5 w-3.5" aria-hidden="true" />
                  {commune.eta}
                </span>
              </div>
            </div>
          ))}

          <div className="flex flex-col gap-5 bg-erea-ink p-6 text-white sm:col-span-2 sm:flex-row sm:items-center sm:justify-between lg:col-span-4">
            <div className="flex items-start gap-4">
              <span className="grid h-10 w-10 shrink-0 place-items-center rounded-full border border-white/15">
                <MapPin className="h-4 w-4 text-erea-yellow" aria-hidden="true" />
              </span>
              <div>
                <h3 className="font-display text-base font-bold text-white">
                  Votre commune n’est pas encore listée ?
                </h3>
                <p className="mt-1 max-w-xl text-xs leading-relaxed text-white/55">
                  Le réseau s’étend progressivement aux 24 communes. Écrivez-nous pour
                  être prévenu dès l’ouverture de votre zone.
                </p>
              </div>
            </div>
            <Link
              to="/contact"
              className="inline-flex shrink-0 items-center gap-2 text-xs font-semibold text-erea-yellow hover:text-white"
            >
              Demander une ouverture
              <ArrowRight className="h-3.5 w-3.5" aria-hidden="true" />
            </Link>
          </div>
        </div>

        <div className="mt-6 flex flex-col gap-4 rounded-2xl border border-amber-200 bg-amber-50 p-5 sm:flex-row sm:items-center sm:justify-between">
          <div className="flex items-start gap-3">
            <ShieldAlert className="mt-0.5 h-5 w-5 shrink-0 text-amber-600" aria-hidden="true" />
            <p className="text-[0.8125rem] leading-relaxed text-amber-950">
              <strong className="font-semibold">Floutage des coordonnées.</strong>{' '}
              Les positions GPS et les numéros des clients restent anonymisés
              jusqu’à l’acceptation formelle de la mission par l’artisan.
            </p>
          </div>
          <Link
            to="/confidentialite"
            className="shrink-0 text-xs font-semibold text-amber-900 underline decoration-amber-400 decoration-2 underline-offset-4 hover:text-erea-ink"
          >
            Détail du dispositif
          </Link>
        </div>

        <div className="mt-16">
          <p className="text-[11px] font-semibold uppercase tracking-[0.14em] text-erea-muted">
            Règlements acceptés
          </p>
          <div className="mt-5 grid grid-cols-1 gap-px overflow-hidden rounded-2xl border border-erea-line bg-erea-line sm:grid-cols-2 lg:grid-cols-4">
            {PAYMENT_METHODS.map((method) => (
              <div key={method.name} className="bg-white p-5">
                <p className="font-display text-sm font-bold text-erea-ink">{method.name}</p>
                <p className="mt-2 text-xs leading-relaxed text-erea-muted">
                  {method.description}
                </p>
              </div>
            ))}
          </div>
        </div>
      </div>
    </section>
  );
}
