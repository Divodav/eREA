import React from 'react';
import {
  ArrowRight,
  BadgeCheck,
  Banknote,
  Clock3,
  MapPin,
  ShieldCheck,
  Star,
} from 'lucide-react';
import { Link } from 'react-router-dom';
import { Eyebrow, Reveal } from './ui';

const STEPS = [
  { label: 'Acceptée', time: '14:02', state: 'done' },
  { label: 'En route', time: '12 min', state: 'active' },
  { label: 'Prestation', time: '14:30', state: 'next' },
];

export default function HeroSection() {
  return (
    <section className="relative overflow-hidden border-b border-erea-line bg-erea-paper">
      <div
        aria-hidden="true"
        className="pointer-events-none absolute inset-0 bg-[radial-gradient(60%_55%_at_78%_18%,rgba(255,204,0,0.16),transparent_70%)]"
      />
      <div
        aria-hidden="true"
        className="pointer-events-none absolute inset-y-0 left-1/2 hidden w-px bg-erea-line/70 lg:block"
      />

      <div className="shell relative grid grid-cols-1 gap-14 pb-14 pt-12 lg:grid-cols-12 lg:gap-10 lg:pb-20 lg:pt-20">
        <div className="lg:col-span-7">
          <Reveal>
            <Eyebrow>Kinshasa · 24 communes</Eyebrow>
          </Reveal>

          <Reveal delay={60}>
            <h1 className="display-xl mt-6">
              Votre style,
              <br />
              à Kinshasa,
              <br />
              <span className="marker">en un clic.</span>
            </h1>
          </Reveal>

          <Reveal delay={120}>
            <p className="lead mt-7 max-w-xl">
              Coiffure afro, barbier, manucure, maquillage et soins du visage.
              Réservez un artisan certifié à domicile ou en salon, dans votre
              commune. Le tarif est fixé avant la validation.
            </p>
          </Reveal>

          <Reveal delay={180}>
            <div className="mt-9 flex flex-col gap-3 sm:flex-row sm:items-center">
              <Link to="/#services" className="btn btn-primary">
                Choisir une prestation
                <ArrowRight className="h-4 w-4" aria-hidden="true" />
              </Link>
              <Link to="/#devenir-pro" className="btn btn-outline">
                Devenir artisan eREA Pro
              </Link>
            </div>
            <p className="mt-4 flex flex-wrap items-center gap-x-5 gap-y-2 text-xs text-erea-muted">
              <span className="inline-flex items-center gap-1.5">
                <Banknote className="h-3.5 w-3.5 text-erea-ink" aria-hidden="true" />
                Paiement cash ou Mobile Money
              </span>
              <span className="inline-flex items-center gap-1.5">
                <ShieldCheck className="h-3.5 w-3.5 text-erea-ink" aria-hidden="true" />
                Sans frais de réservation
              </span>
            </p>
          </Reveal>

          <Reveal delay={240}>
            <dl className="mt-10 grid grid-cols-2 gap-y-6 border-t border-erea-line pt-7 sm:grid-cols-4">
              {[
                ['4,9/5', '1 200+ avis'],
                ['24', 'communes couvertes'],
                ['12 min', 'ETA médiane'],
                ['KYC', 'artisans vérifiés'],
              ].map(([value, label]) => (
                <div key={label} className="pr-4">
                  <dt className="font-display text-lg font-extrabold tracking-tight text-erea-ink">
                    {value}
                  </dt>
                  <dd className="mt-1 text-[11px] uppercase tracking-[0.12em] text-erea-muted">
                    {label}
                  </dd>
                </div>
              ))}
            </dl>
          </Reveal>
        </div>

        <div className="lg:col-span-5">
          <Reveal delay={160} className="relative mx-auto w-full max-w-[420px] lg:mt-6">
            <div
              aria-hidden="true"
              className="absolute -right-6 -top-8 h-40 w-40 rounded-full border border-erea-yellow/60 bg-erea-yellow/10"
            />

            <article className="relative rounded-[1.5rem] border border-erea-line bg-white p-5 shadow-ticket">
              <header className="flex items-center justify-between gap-3">
                <div>
                  <p className="font-mono text-[10px] uppercase tracking-[0.14em] text-erea-muted">
                    Réservation ER-2481
                  </p>
                  <p className="mt-1 font-display text-base font-bold text-erea-ink">
                    Coupe dégradé & barbe
                  </p>
                </div>
                <span className="inline-flex items-center gap-1.5 rounded-full bg-emerald-50 px-2.5 py-1 text-[10px] font-bold uppercase tracking-wide text-emerald-700">
                  <span className="h-1.5 w-1.5 animate-pulse-dot rounded-full bg-emerald-500" />
                  En route
                </span>
              </header>

              <div className="mt-5 flex items-center gap-3 rounded-2xl bg-erea-paper p-3">
                <span className="grid h-11 w-11 shrink-0 place-items-center rounded-full bg-erea-yellow font-display text-sm font-extrabold text-erea-ink">
                  JM
                </span>
                <div className="min-w-0 flex-1">
                  <p className="truncate text-sm font-semibold text-erea-ink">
                    Junior Malonga
                  </p>
                  <p className="truncate text-xs text-erea-muted">
                    Barbier · Gombe · depuis 2023
                  </p>
                </div>
                <span className="inline-flex shrink-0 items-center gap-1 text-xs font-bold text-erea-ink">
                  <Star className="h-3.5 w-3.5 fill-erea-yellow text-erea-yellow" aria-hidden="true" />
                  4,9
                </span>
              </div>

              <ol className="mt-5 grid grid-cols-3 gap-2">
                {STEPS.map((step, index) => (
                  <li key={step.label} className="relative">
                    <div className="flex items-center gap-2">
                      <span
                        className={`h-2 w-2 shrink-0 rounded-full ${
                          step.state === 'next' ? 'bg-erea-line' : 'bg-erea-ink'
                        }`}
                      />
                      <span
                        className={`h-px flex-1 ${
                          index === STEPS.length - 1
                            ? 'bg-transparent'
                            : step.state === 'next'
                              ? 'bg-erea-line'
                              : 'bg-erea-ink/20'
                        }`}
                      />
                    </div>
                    <p className="mt-2 text-[10px] font-semibold uppercase tracking-[0.1em] text-erea-muted">
                      {step.label}
                    </p>
                    <p className="text-xs font-bold text-erea-ink">{step.time}</p>
                  </li>
                ))}
              </ol>

              <dl className="mt-5 space-y-2.5 border-t border-erea-line pt-4 text-sm">
                <div className="flex items-baseline justify-between gap-4">
                  <dt className="text-erea-muted">Prestation</dt>
                  <dd className="tnum font-semibold text-erea-ink">25 000 FC</dd>
                </div>
                <div className="flex items-baseline justify-between gap-4">
                  <dt className="text-erea-muted">Déplacement · 3,2 km</dt>
                  <dd className="tnum font-semibold text-erea-ink">6 400 FC</dd>
                </div>
                <div className="flex items-baseline justify-between gap-4 border-t border-erea-line pt-3">
                  <dt className="text-xs font-semibold uppercase tracking-[0.12em] text-erea-ink">
                    Total garanti
                  </dt>
                  <dd className="tnum font-display text-xl font-extrabold text-erea-ink">
                    31 400 FC
                  </dd>
                </div>
              </dl>

              <div className="mt-4 flex items-center justify-between gap-3 rounded-xl bg-erea-paper px-3 py-2.5">
                <div className="flex min-w-0 items-center gap-2.5">
                  <span className="grid h-7 w-7 shrink-0 place-items-center rounded-lg bg-erea-ink">
                    <MapPin className="h-3.5 w-3.5 text-erea-yellow" aria-hidden="true" />
                  </span>
                  <div className="min-w-0">
                    <p className="truncate text-[11px] font-semibold text-erea-ink">
                      48 pros actifs · Gombe
                    </p>
                    <p className="truncate text-[10px] text-erea-muted">
                      Position partagée après acceptation
                    </p>
                  </div>
                </div>
                <BadgeCheck className="h-4 w-4 shrink-0 text-erea-ink" aria-hidden="true" />
              </div>

              <p className="mt-3 flex items-center gap-1.5 text-[11px] text-erea-muted">
                <Banknote className="h-3.5 w-3.5" aria-hidden="true" />
                Réglé en cash à l'artisan à la fin du soin.
              </p>
            </article>

            <p className="mt-5 flex items-center justify-center gap-2 text-[11px] text-erea-muted">
              <Clock3 className="h-3.5 w-3.5" aria-hidden="true" />
              Une demande, plusieurs artisans sollicités en moins d'une minute.
            </p>
          </Reveal>
        </div>
      </div>
    </section>
  );
}
