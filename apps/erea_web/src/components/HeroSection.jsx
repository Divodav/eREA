import React from 'react';
import { ArrowRight, Star, ShieldCheck, MapPin, Sparkles, CheckCircle2, Smartphone } from 'lucide-react';

export default function HeroSection() {
  return (
    <section className="relative overflow-hidden bg-gradient-to-b from-zinc-50 via-white to-zinc-50/50 pt-12 pb-20 lg:pt-20 lg:pb-28">
      {/* Background radial glow */}
      <div className="absolute top-0 left-1/2 -translate-x-1/2 w-full max-w-7xl h-96 bg-gradient-to-b from-yellow-200/20 to-transparent blur-3xl pointer-events-none" />

      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 relative">
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-12 lg:gap-8 items-center">
          
          {/* Left Column: Headlines & CTA */}
          <div className="lg:col-span-7 space-y-6 text-center lg:text-left">
            {/* Live Badge */}
            <div className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-erea-yellow/20 border border-erea-yellow/40 text-erea-black text-xs font-bold tracking-wide">
              <Sparkles className="w-4 h-4 text-erea-yellow" />
              <span>Votre style, en un clic · N°1 de la beauté à Kinshasa</span>
            </div>

            {/* Main title */}
            <h1 className="font-display font-black text-4xl sm:text-5xl lg:text-6xl text-zinc-950 tracking-tight leading-[1.08]">
              L'excellence de la beauté,{' '}
              <span className="relative inline-block">
                <span className="relative z-10 text-zinc-950">à votre porte</span>
                <span className="absolute bottom-1.5 left-0 w-full h-3 bg-erea-yellow -z-0 rounded-sm" />
              </span>{' '}
              à Kinshasa.
            </h1>

            {/* Description */}
            <p className="text-lg text-zinc-600 max-w-2xl mx-auto lg:mx-0 leading-relaxed font-normal">
              Coiffure afro, coupes barbier modernes, manucure gel, tresses artistiques et soins visage. Choisissez votre artisan certifié ou salon partenaire dans l'une des 24 communes.
            </p>

            {/* CTA Group */}
            <div className="flex flex-col sm:flex-row items-center justify-center lg:justify-start gap-4 pt-2">
              <a
                href="#services"
                className="w-full sm:w-auto inline-flex items-center justify-center gap-3 px-8 py-4 rounded-2xl bg-erea-yellow hover:bg-erea-yellowHover text-erea-black font-display font-extrabold text-base shadow-lg shadow-yellow-500/20 hover:scale-[1.02] active:scale-[0.98] transition-all"
              >
                <span>Choisir une prestation</span>
                <ArrowRight className="w-5 h-5" />
              </a>

              <a
                href="#devenir-pro"
                className="w-full sm:w-auto inline-flex items-center justify-center gap-2 px-7 py-4 rounded-2xl bg-zinc-950 hover:bg-zinc-900 text-white font-display font-bold text-base shadow-md hover:scale-[1.02] active:scale-[0.98] transition-all"
              >
                <span>Devenir Artisan eREA Pro</span>
              </a>
            </div>

            {/* Trust points */}
            <div className="pt-6 grid grid-cols-2 sm:grid-cols-3 gap-4 border-t border-zinc-200/80">
              <div className="flex items-center gap-2 text-left">
                <ShieldCheck className="w-5 h-5 text-emerald-600 flex-shrink-0" />
                <span className="text-xs font-semibold text-zinc-700">Pros vérifiés KYC</span>
              </div>
              <div className="flex items-center gap-2 text-left">
                <MapPin className="w-5 h-5 text-erea-yellow flex-shrink-0" />
                <span className="text-xs font-semibold text-zinc-700">24 Communes Kin</span>
              </div>
              <div className="flex items-center gap-2 text-left col-span-2 sm:col-span-1">
                <Star className="w-5 h-5 text-amber-500 fill-amber-500 flex-shrink-0" />
                <span className="text-xs font-semibold text-zinc-700">4.9/5 (1 200+ avis)</span>
              </div>
            </div>
          </div>

          {/* Right Column: Smartphone interactive mock */}
          <div className="lg:col-span-5 flex justify-center">
            <div className="relative w-full max-w-sm">
              
              {/* Outer phone frame */}
              <div className="relative mx-auto rounded-[2.5rem] bg-zinc-950 p-3.5 shadow-2xl ring-1 ring-zinc-800">
                {/* Phone screen */}
                <div className="rounded-[2rem] bg-white overflow-hidden border border-zinc-200 p-4 space-y-4">
                  
                  {/* Top bar inside mock */}
                  <div className="flex items-center justify-between pb-2 border-b border-zinc-100">
                    <div className="flex items-center gap-2">
                      <img src="/favicon.png" alt="eREA" className="w-7 h-7 rounded-lg object-cover shadow-sm" />
                      <span className="font-display font-extrabold text-xs">eREA Client Kinshasa</span>
                    </div>
                    <span className="px-2 py-0.5 rounded-full bg-emerald-100 text-emerald-700 text-[10px] font-bold">
                      ● En direct
                    </span>
                  </div>

                  {/* Active booking notification card */}
                  <div className="p-3.5 rounded-2xl bg-amber-50 border border-amber-200/80 space-y-2">
                    <div className="flex items-center justify-between text-xs">
                      <span className="font-bold text-zinc-900">Artisan en route</span>
                      <span className="font-black text-amber-700">ETA 12 min</span>
                    </div>
                    <div className="flex items-center gap-3">
                      <div className="w-10 h-10 rounded-full bg-zinc-200 border-2 border-erea-yellow flex items-center justify-center font-bold text-xs">
                        JM
                      </div>
                      <div className="flex-1 min-w-0">
                        <p className="text-xs font-bold truncate">Junior Malonga (Barbier)</p>
                        <p className="text-[11px] text-zinc-500 truncate">Arrive à Gombe, Av. du Port</p>
                      </div>
                    </div>
                  </div>

                  {/* Quick services list in mock */}
                  <div className="space-y-2">
                    <p className="text-[11px] font-bold text-zinc-400 uppercase tracking-wider">Soins recommandés</p>
                    
                    <div className="p-2.5 rounded-xl border border-zinc-200 hover:border-zinc-300 flex items-center justify-between text-xs">
                      <div>
                        <p className="font-bold text-zinc-900">Coupe Dégradé & Barbe</p>
                        <p className="text-[11px] text-zinc-500">35 min · À domicile</p>
                      </div>
                      <span className="font-extrabold text-zinc-900">15 000 FC</span>
                    </div>

                    <div className="p-2.5 rounded-xl border border-zinc-200 hover:border-zinc-300 flex items-center justify-between text-xs">
                      <div>
                        <p className="font-bold text-zinc-900">Tresses Knotless Afro</p>
                        <p className="text-[11px] text-zinc-500">90 min · À domicile / Salon</p>
                      </div>
                      <span className="font-extrabold text-zinc-900">35 000 FC</span>
                    </div>

                    <div className="p-2.5 rounded-xl border border-zinc-200 hover:border-zinc-300 flex items-center justify-between text-xs">
                      <div>
                        <p className="font-bold text-zinc-900">Manucure & Gel UV</p>
                        <p className="text-[11px] text-zinc-500">50 min · Express</p>
                      </div>
                      <span className="font-extrabold text-zinc-900">22 000 FC</span>
                    </div>
                  </div>

                  {/* Payment reminder banner */}
                  <div className="px-3 py-2 rounded-xl bg-zinc-900 text-white flex items-center justify-between text-[11px]">
                    <span className="font-medium text-zinc-300">Tarif garanti d’avance :</span>
                    <span className="font-bold text-erea-yellow">Règlement Cash (CDF / USD)</span>
                  </div>
                </div>
              </div>

              {/* Floating badge */}
              <div className="absolute -bottom-4 -left-6 bg-white p-3 rounded-2xl shadow-xl border border-zinc-200 flex items-center gap-3">
                <div className="w-10 h-10 rounded-xl bg-emerald-500/10 flex items-center justify-center text-emerald-600 font-bold">
                  <CheckCircle2 className="w-6 h-6" />
                </div>
                <div>
                  <p className="text-xs font-bold text-zinc-900">24 Communes actives</p>
                  <p className="text-[11px] text-zinc-500">Couverture GPS Kinshasa</p>
                </div>
              </div>

            </div>
          </div>

        </div>
      </div>
    </section>
  );
}
