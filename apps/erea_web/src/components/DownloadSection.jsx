import React from 'react';
import { Smartphone, Download, CheckCircle2, Apple } from 'lucide-react';

export default function DownloadSection() {
  return (
    <section id="telecharger" className="py-20 bg-zinc-900 text-white relative">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="grid grid-cols-1 lg:grid-cols-2 gap-12 items-center">
          
          {/* App Client */}
          <div className="rounded-3xl bg-zinc-950 p-8 sm:p-10 border border-zinc-800 space-y-6 flex flex-col justify-between">
            <div className="space-y-4">
              <div className="w-12 h-12 rounded-2xl overflow-hidden shadow-md">
                <img src="/favicon.png" alt="eREA Client" className="w-full h-full object-cover" />
              </div>
              <span className="text-xs font-bold uppercase tracking-wider text-erea-yellow block">
                Pour les Clients
              </span>
              <h3 className="font-display font-black text-2xl sm:text-3xl text-white">
                Télécharger eREA Client
              </h3>
              <p className="text-sm text-zinc-400 leading-relaxed">
                Réservez vos soins de coiffure, barbier et beauté en 3 clics. Suivez l'artisan en temps réel dans votre commune et payez Cash ou Mobile Money.
              </p>
              <ul className="space-y-2 text-xs text-zinc-300">
                <li className="flex items-center gap-2">
                  <CheckCircle2 className="w-4 h-4 text-emerald-400 flex-shrink-0" />
                  Catalogue complet des artisans vérifiés
                </li>
                <li className="flex items-center gap-2">
                  <CheckCircle2 className="w-4 h-4 text-emerald-400 flex-shrink-0" />
                  Notifications SMS & WhatsApp de suivi
                </li>
              </ul>
            </div>

            <div className="pt-4 flex flex-col sm:flex-row gap-3">
              <a
                href="#telecharger"
                className="flex-1 inline-flex items-center justify-center gap-2 px-5 py-3 rounded-xl bg-erea-yellow hover:bg-erea-yellowHover text-erea-black font-extrabold text-xs shadow-sm transition-all"
              >
                <Download className="w-4 h-4" />
                <span>Télécharger Android (.APK)</span>
              </a>
              <a
                href="#telecharger"
                className="flex-1 inline-flex items-center justify-center gap-2 px-5 py-3 rounded-xl bg-zinc-800 hover:bg-zinc-700 text-white font-bold text-xs transition-all"
              >
                <Apple className="w-4 h-4" />
                <span>Bientôt sur iOS App Store</span>
              </a>
            </div>
          </div>

          {/* App Pro */}
          <div className="rounded-3xl bg-zinc-950 p-8 sm:p-10 border border-zinc-800 space-y-6 flex flex-col justify-between">
            <div className="space-y-4">
              <div className="relative w-12 h-12">
                <div className="w-12 h-12 rounded-2xl overflow-hidden shadow-md">
                  <img src="/favicon.png" alt="eREA Pro" className="w-full h-full object-cover" />
                </div>
                <span className="absolute -bottom-1 -right-1 px-1.5 py-0.5 rounded bg-emerald-500 text-zinc-950 text-[9px] font-black uppercase tracking-wider">
                  PRO
                </span>
              </div>
              <span className="text-xs font-bold uppercase tracking-wider text-emerald-400 block">
                Pour les Artisans & Salons
              </span>
              <h3 className="font-display font-black text-2xl sm:text-3xl text-white">
                Télécharger eREA Pro
              </h3>
              <p className="text-sm text-zinc-400 leading-relaxed">
                Gérez votre agenda, recevez des demandes de proximité instantanées, suivez vos gains quotidiens et retirez sur votre Mobile Money.
              </p>
              <ul className="space-y-2 text-xs text-zinc-300">
                <li className="flex items-center gap-2">
                  <CheckCircle2 className="w-4 h-4 text-emerald-400 flex-shrink-0" />
                  Commission fixe 20% · Vous gardez 80%
                </li>
                <li className="flex items-center gap-2">
                  <CheckCircle2 className="w-4 h-4 text-emerald-400 flex-shrink-0" />
                  Paiements et retraits quotidiens sécurisés
                </li>
              </ul>
            </div>

            <div className="pt-4 flex flex-col sm:flex-row gap-3">
              <a
                href="#telecharger"
                className="flex-1 inline-flex items-center justify-center gap-2 px-5 py-3 rounded-xl bg-white hover:bg-zinc-100 text-zinc-950 font-extrabold text-xs shadow-sm transition-all"
              >
                <Download className="w-4 h-4" />
                <span>Télécharger eREA Pro (.APK)</span>
              </a>
              <a
                href="https://wa.me/243810000000?text=Bonjour%20eREA%2C%20je%20souhaite%20m%27inscrire%20comme%20Pro"
                target="_blank"
                rel="noopener noreferrer"
                className="flex-1 inline-flex items-center justify-center gap-2 px-5 py-3 rounded-xl bg-emerald-600 hover:bg-emerald-500 text-white font-bold text-xs transition-all"
              >
                <span>Inscription via WhatsApp</span>
              </a>
            </div>
          </div>

        </div>
      </div>
    </section>
  );
}
