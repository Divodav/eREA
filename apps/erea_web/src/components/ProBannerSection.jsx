import React from 'react';
import { ArrowRight, CheckCircle2, Clock, ShieldCheck, Smartphone, TrendingUp } from 'lucide-react';
import { Eyebrow, Reveal } from './ui';

const BENEFITS = [
  {
    icon: TrendingUp,
    title: '80 % de gains nets',
    description:
      'Commission fixe de 20 %, sans abonnement ni frais d’activation. Vous encaissez le soin en espèces, la commission est débitée du wallet Pro.',
  },
  {
    icon: Clock,
    title: 'Des horaires que vous décidez',
    description:
      'Le mode Live s’active et se coupe en un geste. Aucune pénalité pour une journée sans disponibilité.',
  },
  {
    icon: Smartphone,
    title: 'Recharge Mobile Money',
    description:
      'M-Pesa, Orange Money, Airtel Money ou Afrimoney : le wallet est crédité dès confirmation du paiement.',
  },
  {
    icon: ShieldCheck,
    title: 'Clients identifiés',
    description:
      'Chaque commande est tracée, chaque annulation abusive est documentée. Les rendez-vous fantômes disparaissent.',
  },
];

const BARS = [
  { day: 'Lun', value: 42 },
  { day: 'Mar', value: 58 },
  { day: 'Mer', value: 34 },
  { day: 'Jeu', value: 76 },
  { day: 'Ven', value: 92 },
  { day: 'Sam', value: 64 },
  { day: 'Dim', value: 48 },
];

export default function ProBannerSection() {
  const max = Math.max(...BARS.map((bar) => bar.value));

  return (
    <section id="devenir-pro" className="relative overflow-hidden bg-erea-onyx py-20 text-white lg:py-28">
      <div
        aria-hidden="true"
        className="pointer-events-none absolute inset-0 opacity-[0.07] [background-image:linear-gradient(to_right,#fff_1px,transparent_1px)] [background-size:12.5%_100%]"
      />
      <div
        aria-hidden="true"
        className="pointer-events-none absolute -right-24 -top-24 h-96 w-96 rounded-full border border-erea-yellow/20 bg-erea-yellow/5 blur-2xl"
      />

      <div className="shell relative grid grid-cols-1 gap-14 lg:grid-cols-12 lg:gap-16">
        <div className="lg:col-span-7">
          <Reveal>
            <Eyebrow dark>Espace artisans & salons</Eyebrow>
            <h2 className="display-lg mt-5 !text-white">
              Votre talent mérite
              <br />
              <span className="text-erea-yellow">un meilleur tarif.</span>
            </h2>
            <p className="mt-5 max-w-xl text-[0.9375rem] leading-relaxed text-white/65">
              Rejoignez le réseau eREA Pro et recevez des demandes qualifiées
              autour de vous. Vous fixez vos tarifs, vous choisissez vos
              disponibilités, nous gérons la mise en relation et la traçabilité.
            </p>
          </Reveal>

          <div className="mt-10 grid gap-px overflow-hidden rounded-2xl border border-erea-lineDark bg-erea-lineDark sm:grid-cols-2">
            {BENEFITS.map((benefit, index) => {
              const Icon = benefit.icon;
              return (
                <Reveal key={benefit.title} delay={index * 60} className="h-full">
                  <div className="h-full bg-erea-onyx p-5">
                    <Icon className="h-4 w-4 text-erea-yellow" aria-hidden="true" />
                    <h3 className="mt-3 font-display text-sm font-bold text-white">
                      {benefit.title}
                    </h3>
                    <p className="mt-2 text-xs leading-relaxed text-white/55">
                      {benefit.description}
                    </p>
                  </div>
                </Reveal>
              );
            })}
          </div>

          <Reveal delay={120}>
            <div className="mt-10 flex flex-col gap-3 sm:flex-row">
              <a
                href="/contact"
                className="btn btn-primary"
              >
                Découvrir eREA Pro
                <ArrowRight className="h-4 w-4" aria-hidden="true" />
              </a>
              <a href="#faq" className="btn btn-ghost-dark">
                Critères de sélection
              </a>
            </div>
            <p className="mt-4 flex items-center gap-2 text-[11px] text-white/45">
              <CheckCircle2 className="h-3.5 w-3.5 text-erea-yellow" aria-hidden="true" />
              Le parcours de candidature ouvrira avec l’application eREA Pro.
            </p>
          </Reveal>
        </div>

        <div className="lg:col-span-5">
          <Reveal delay={100}>
            <article className="rounded-[1.5rem] border border-erea-lineDark bg-erea-coal p-6">
              <header className="flex items-start justify-between gap-4 border-b border-erea-lineDark pb-5">
                <div>
                  <p className="text-[10px] uppercase tracking-[0.16em] text-white/45">
                    Wallet Pro · CDF
                  </p>
                  <p className="mt-1 font-display text-sm font-bold text-white">
                    Gains de la semaine
                  </p>
                </div>
                <span className="inline-flex items-center gap-1.5 rounded-full bg-emerald-400/10 px-2.5 py-1 text-[10px] font-bold uppercase tracking-wide text-emerald-300">
                  <span className="h-1.5 w-1.5 animate-pulse-dot rounded-full bg-emerald-400" />
                  Live actif
                </span>
              </header>

              <div className="flex items-end justify-between gap-4 pt-5">
                <div>
                  <p className="tnum font-display text-[2.25rem] font-extrabold leading-none text-white">
                    268 000
                  </p>
                  <p className="mt-1 text-[11px] text-white/45">
                    soit 94 $ · 7 prestations terminées
                  </p>
                </div>
                <p className="text-right text-[11px] font-semibold text-emerald-300">
                  +18 %
                  <span className="block text-[10px] font-normal text-white/40">
                    vs semaine passée
                  </span>
                </p>
              </div>

              <div className="mt-7 flex h-28 items-end gap-2" role="img" aria-label="Gains des sept derniers jours">
                {BARS.map((bar) => (
                  <div key={bar.day} className="flex h-full flex-1 flex-col items-center justify-end gap-2">
                    <div
                      className="w-full rounded-sm bg-erea-yellow/25 transition-colors hover:bg-erea-yellow"
                      style={{ height: `${Math.max(8, (bar.value / max) * 100)}%` }}
                    />
                    <span className="text-[9px] uppercase tracking-wide text-white/35">
                      {bar.day.slice(0, 1)}
                    </span>
                  </div>
                ))}
              </div>

              <dl className="mt-6 space-y-3 border-t border-erea-lineDark pt-5 text-xs">
                <div className="flex items-center justify-between gap-4">
                  <dt className="text-white/50">Commission eREA prélevée</dt>
                  <dd className="font-semibold text-white">20 %</dd>
                </div>
                <div className="flex items-center justify-between gap-4">
                  <dt className="text-white/50">Dernière recharge</dt>
                  <dd className="font-semibold text-white">M-Pesa · 15 000 CDF</dd>
                </div>
              </dl>

              <p className="mt-5 rounded-xl border border-erea-yellow/25 bg-erea-yellow/10 px-4 py-3 text-[11px] font-medium leading-relaxed text-erea-yellow">
                Vérification KYC prévue dans le parcours eREA Pro
                par l’équipe de Kinshasa.
              </p>
            </article>
          </Reveal>
        </div>
      </div>
    </section>
  );
}
