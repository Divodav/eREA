import React from 'react';
import { Search, Navigation, CreditCard, CheckCircle } from 'lucide-react';

export default function HowItWorksSection() {
  const steps = [
    {
      number: '01',
      icon: Search,
      title: 'Sélectionnez votre prestation',
      description: 'Parcourez le catalogue de soins, choisissez la coiffure, coupe ou manucure de votre choix et précisez le créneau souhaité.'
    },
    {
      number: '02',
      icon: Navigation,
      title: 'Suivi de l’artisan en direct',
      description: 'Notre algorithme attribue le meilleur professionnel disponible à proximité. Suivez son arrivée en direct sur la carte interactive de Kinshasa.'
    },
    {
      number: '03',
      icon: CreditCard,
      title: 'Tarif garanti & Règlement Cash',
      description: 'Le prix exact (soin + déplacement kilométrique) est fixé avant la commande en CDF ou USD. Vous réglez directement l’artisan en espèces à la fin de la prestation, sans frais cachés.'
    }
  ];

  return (
    <section id="comment-ca-marche" className="py-20 bg-zinc-950 text-white relative overflow-hidden">
      {/* Background accents */}
      <div className="absolute top-1/2 left-0 -translate-y-1/2 w-96 h-96 bg-yellow-500/10 rounded-full blur-3xl pointer-events-none" />

      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 relative">
        <div className="text-center max-w-3xl mx-auto space-y-4 mb-16">
          <span className="px-3.5 py-1 rounded-full bg-zinc-800 text-erea-yellow text-xs font-bold uppercase tracking-wider">
            Simplicité & Rapidité
          </span>
          <h2 className="font-display font-black text-3xl sm:text-4xl lg:text-5xl tracking-tight">
            Comment fonctionne eREA ?
          </h2>
          <p className="text-zinc-400 text-base">
            Profiter d'un soin de beauté haut de gamme à Kinshasa n'a jamais été aussi simple, rapide et sécurisé.
          </p>
        </div>

        {/* Steps Grid */}
        <div className="grid grid-cols-1 md:grid-cols-3 gap-8 relative">
          {steps.map((step, idx) => {
            const Icon = step.icon;
            return (
              <div
                key={step.number}
                className="relative rounded-3xl bg-zinc-900/80 border border-zinc-800 p-8 space-y-6 flex flex-col justify-between hover:border-yellow-500/40 transition-colors"
              >
                <div>
                  <div className="flex items-center justify-between mb-6">
                    <span className="font-display font-black text-4xl text-zinc-700/80">
                      {step.number}
                    </span>
                    <div className="w-12 h-12 rounded-2xl bg-erea-yellow/20 flex items-center justify-center text-erea-yellow">
                      <Icon className="w-6 h-6" />
                    </div>
                  </div>
                  <h3 className="font-display font-bold text-xl text-white mb-3">
                    {step.title}
                  </h3>
                  <p className="text-sm text-zinc-400 leading-relaxed">
                    {step.description}
                  </p>
                </div>

                <div className="flex items-center gap-2 pt-4 border-t border-zinc-800/80 text-xs font-semibold text-emerald-400">
                  <CheckCircle className="w-4 h-4" />
                  <span>Garantie Qualité eREA Kinshasa</span>
                </div>
              </div>
            );
          })}
        </div>

      </div>
    </section>
  );
}
