import React from 'react';
import { Sparkles, DollarSign, Clock, ShieldCheck, ArrowRight, Smartphone } from 'lucide-react';

export default function ProBannerSection() {
  const benefits = [
    {
      icon: DollarSign,
      title: '80% de gains nets pour vous',
      description: 'Commission fixe et transparente de seulement 20%. Vous conservez l’essentiel du fruit de votre travail.'
    },
    {
      icon: Clock,
      title: 'Liberté totale d’horaires',
      description: 'Activez le bouton "Live" lorsque vous êtes prêt à recevoir des courses, coupez-le quand vous vous reposez.'
    },
    {
      icon: Smartphone,
      title: 'Encaissement Cash immédiat',
      description: 'Vous encaissez 100 % du montant en espèces directement auprès du client dès la fin du soin. Votre wallet prépayé se recharge facilement via Mobile Money.'
    },
    {
      icon: ShieldCheck,
      title: 'Sécurité et clients vérifiés',
      description: 'Chaque commande est enregistrée et tracée. Les faux rendez-vous et les impayés sont éliminés.'
    }
  ];

  return (
    <section id="devenir-pro" className="py-20 bg-zinc-950 text-white relative overflow-hidden">
      {/* Background decorations */}
      <div className="absolute top-0 right-0 w-96 h-96 bg-yellow-400/10 rounded-full blur-3xl pointer-events-none" />

      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 relative">
        <div className="rounded-[2.5rem] bg-gradient-to-br from-zinc-900 via-zinc-900/90 to-zinc-950 border border-zinc-800 p-8 sm:p-12 lg:p-16">
          <div className="grid grid-cols-1 lg:grid-cols-12 gap-12 items-center">
            
            {/* Left Content */}
            <div className="lg:col-span-7 space-y-6">
              <div className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-erea-yellow/20 text-erea-yellow text-xs font-bold tracking-wide">
                <Sparkles className="w-4 h-4 text-erea-yellow" />
                <span>Espace Artisans & Prestataires</span>
              </div>

              <h2 className="font-display font-black text-3xl sm:text-4xl lg:text-5xl text-white tracking-tight leading-tight">
                Coiffeur, Barbier, Esthéticienne ?{' '}
                <span className="text-erea-yellow">Boostez vos revenus</span> à Kinshasa.
              </h2>

              <p className="text-zinc-400 text-base leading-relaxed">
                Rejoignez le réseau eREA Pro et accédez chaque jour à des dizaines de clients solvables prêts à réserver vos prestations, à domicile ou dans votre salon.
              </p>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-6 pt-2">
                {benefits.map((b) => {
                  const Icon = b.icon;
                  return (
                    <div key={b.title} className="flex gap-3 text-left">
                      <div className="w-10 h-10 rounded-xl bg-zinc-800 border border-zinc-700 flex items-center justify-center text-erea-yellow flex-shrink-0">
                        <Icon className="w-5 h-5" />
                      </div>
                      <div>
                        <h4 className="font-bold text-sm text-white">{b.title}</h4>
                        <p className="text-xs text-zinc-400 mt-1 leading-relaxed">{b.description}</p>
                      </div>
                    </div>
                  );
                })}
              </div>

              <div className="pt-6 flex flex-col sm:flex-row items-center gap-4">
                <a
                  href="https://wa.me/243810000000?text=Bonjour%20eREA%2C%20je%20suis%20artisan%20et%20je%20souhaite%20m%27inscrire%20sur%20eREA%20Pro"
                  target="_blank"
                  rel="noopener noreferrer"
                  className="w-full sm:w-auto inline-flex items-center justify-center gap-3 px-8 py-4 rounded-2xl bg-erea-yellow hover:bg-erea-yellowHover text-erea-black font-display font-extrabold text-sm shadow-lg transition-all"
                >
                  <span>Postuler pour eREA Pro</span>
                  <ArrowRight className="w-4 h-4" />
                </a>
                <a
                  href="#faq"
                  className="w-full sm:w-auto inline-flex items-center justify-center gap-2 px-6 py-4 rounded-2xl bg-zinc-800 hover:bg-zinc-700 text-white font-bold text-sm transition-all"
                >
                  <span>Critères de sélection</span>
                </a>
              </div>
            </div>

            {/* Right Card / Pro App Snapshot */}
            <div className="lg:col-span-5 flex justify-center">
              <div className="w-full max-w-sm p-6 rounded-3xl bg-zinc-950 border border-zinc-800 shadow-2xl space-y-6">
                <div className="flex items-center justify-between pb-4 border-b border-zinc-800">
                  <div className="flex items-center gap-2.5">
                    <img src="/favicon.png" alt="eREA Pro" className="w-8 h-8 rounded-lg object-cover shadow-sm" />
                    <span className="font-display font-extrabold text-sm text-white">Cockpit Prestataire</span>
                  </div>
                  <span className="px-2.5 py-1 rounded-full bg-emerald-500/20 text-emerald-400 text-xs font-bold">
                    Mode Live Actif
                  </span>
                </div>

                <div className="p-4 rounded-2xl bg-zinc-900 border border-zinc-800 space-y-1">
                  <span className="text-xs text-zinc-400 font-medium">Gains encaissés en espèces aujourd’hui</span>
                  <p className="font-display font-black text-3xl text-white">68 000 FC</p>
                  <p className="text-xs text-emerald-400 font-semibold">4 prestations accomplies · Wallet CDF & USD</p>
                </div>

                <div className="space-y-3">
                  <div className="p-3 rounded-xl bg-zinc-900/60 border border-zinc-800/80 flex items-center justify-between text-xs">
                    <span className="text-zinc-400">Commission eREA</span>
                    <span className="font-bold text-white">20% (déduite du wallet)</span>
                  </div>
                  <div className="p-3 rounded-xl bg-zinc-900/60 border border-zinc-800/80 flex items-center justify-between text-xs">
                    <span className="text-zinc-400">Recharge Wallet Pro</span>
                    <span className="font-bold text-emerald-400">M-Pesa · Orange · Airtel · Afrimoney</span>
                  </div>
                </div>

                <div className="p-3 rounded-xl bg-erea-yellow/10 border border-erea-yellow/30 text-xs text-erea-yellow font-semibold text-center">
                  Vérification KYC en moins de 24 heures à Kinshasa
                </div>
              </div>
            </div>

          </div>
        </div>
      </div>
    </section>
  );
}
