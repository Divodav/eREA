import React, { useState } from 'react';
import { ChevronDown, HelpCircle, MessageCircle } from 'lucide-react';
import { FAQS } from '../data/faqData';

export default function FaqSection() {
  const [openIndex, setOpenIndex] = useState(null);

  const toggleFaq = (index) => {
    setOpenIndex(openIndex === index ? null : index);
  };

  return (
    <section id="faq" className="py-20 bg-white border-t border-zinc-200">
      <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8">
        
        <div className="text-center space-y-4 mb-14">
          <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-zinc-100 text-zinc-800 text-xs font-bold uppercase tracking-wider">
            <HelpCircle className="w-3.5 h-3.5 text-erea-yellow" />
            Questions Fréquentes
          </div>
          <h2 className="font-display font-black text-3xl sm:text-4xl text-zinc-950 tracking-tight">
            Tout ce que vous devez savoir
          </h2>
          <p className="text-zinc-600 text-base">
            Vous avez des interrogations sur les tarifs, les déplacements ou les paiements ? Retrouvez les réponses les plus courantes.
          </p>
        </div>

        {/* FAQ list */}
        <div className="space-y-4">
          {FAQS.map((faq, index) => {
            const isOpen = openIndex === index;
            return (
              <div
                key={faq.question}
                className="rounded-2xl border border-zinc-200 bg-zinc-50/50 overflow-hidden transition-all"
              >
                <button
                  onClick={() => toggleFaq(index)}
                  className="w-full px-6 py-5 flex items-center justify-between text-left gap-4 hover:bg-zinc-100/50 transition-colors"
                >
                  <div className="flex items-center gap-3">
                    <span className="text-[11px] font-extrabold uppercase tracking-wider px-2 py-0.5 rounded bg-zinc-200/70 text-zinc-700">
                      {faq.category}
                    </span>
                    <span className="font-display font-bold text-base text-zinc-900">
                      {faq.question}
                    </span>
                  </div>
                  <ChevronDown
                    className={`w-5 h-5 text-zinc-500 transition-transform flex-shrink-0 ${
                      isOpen ? 'rotate-180 text-black' : ''
                    }`}
                  />
                </button>
                {isOpen && (
                  <div className="px-6 pb-5 pt-1 text-sm text-zinc-600 leading-relaxed border-t border-zinc-200/50">
                    {faq.answer}
                  </div>
                )}
              </div>
            );
          })}
        </div>

        {/* Contact WhatsApp fallback */}
        <div className="mt-12 text-center p-6 rounded-2xl bg-zinc-100 border border-zinc-200 flex flex-col sm:flex-row items-center justify-between gap-4">
          <div className="text-left">
            <h4 className="font-bold text-sm text-zinc-900">Vous avez une autre question ?</h4>
            <p className="text-xs text-zinc-500 mt-0.5">Notre équipe d’assistance est disponible 7j/7 sur WhatsApp.</p>
          </div>
          <a
            href="https://wa.me/243810000000?text=Bonjour%20eREA%2C%20j%27ai%20une%20question%20suppl%C3%A9mentaire"
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex items-center gap-2 px-5 py-2.5 rounded-xl bg-emerald-600 hover:bg-emerald-500 text-white font-bold text-xs shadow-sm transition-all"
          >
            <MessageCircle className="w-4 h-4" />
            <span>Discuter avec l'équipe</span>
          </a>
        </div>

      </div>
    </section>
  );
}
