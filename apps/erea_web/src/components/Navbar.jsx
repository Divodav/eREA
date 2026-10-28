import React, { useState } from 'react';
import { Link, useLocation } from 'react-router-dom';
import { Menu, X, Smartphone, ArrowRight, ShieldCheck } from 'lucide-react';

export default function Navbar() {
  const [isOpen, setIsOpen] = useState(false);
  const location = useLocation();

  const isHome = location.pathname === '/';

  const navLinks = [
    { label: 'Accueil', path: '/' },
    { label: 'Services', path: isHome ? '#services' : '/#services' },
    { label: 'Comment ça marche', path: isHome ? '#comment-ca-marche' : '/#comment-ca-marche' },
    { label: 'Kinshasa 24 Communes', path: isHome ? '#couverture' : '/#couverture' },
    { label: 'Devenir Pro', path: isHome ? '#devenir-pro' : '/#devenir-pro' },
    { label: 'FAQ', path: isHome ? '#faq' : '/#faq' },
  ];

  return (
    <header className="sticky top-0 z-50 bg-white/95 backdrop-blur-md border-b border-zinc-200">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="flex items-center justify-between h-20">
          {/* Logo Officiel */}
          <Link to="/" className="flex items-center group py-1">
            <img
              src="/logo.png"
              alt="eREA — Votre style, en un clic."
              className="h-11 w-auto object-contain group-hover:scale-105 transition-transform duration-200"
            />
          </Link>

          {/* Desktop Navigation */}
          <nav className="hidden md:flex items-center gap-8">
            {navLinks.map((link) => (
              link.path.startsWith('#') || link.path.startsWith('/#') ? (
                <a
                  key={link.label}
                  href={link.path}
                  className="text-sm font-semibold text-zinc-600 hover:text-black transition-colors"
                >
                  {link.label}
                </a>
              ) : (
                <Link
                  key={link.label}
                  to={link.path}
                  className={`text-sm font-semibold transition-colors ${
                    location.pathname === link.path
                      ? 'text-black font-bold'
                      : 'text-zinc-600 hover:text-black'
                  }`}
                >
                  {link.label}
                </Link>
              )
            ))}
          </nav>

          {/* Desktop CTA */}
          <div className="hidden lg:flex items-center gap-4">
            <a
              href="#telecharger"
              className="inline-flex items-center gap-2 px-5 py-2.5 rounded-full bg-zinc-100 hover:bg-zinc-200 text-zinc-900 text-sm font-semibold transition-all"
            >
              <Smartphone className="w-4 h-4 text-zinc-600" />
              <span>App Mobile</span>
            </a>
            <a
              href="#services"
              className="inline-flex items-center gap-2 px-6 py-2.5 rounded-full bg-erea-yellow hover:bg-erea-yellowHover text-erea-black text-sm font-extrabold shadow-sm hover:shadow transition-all"
            >
              <span>Réserver un soin</span>
              <ArrowRight className="w-4 h-4" />
            </a>
          </div>

          {/* Mobile menu button */}
          <div className="flex md:hidden">
            <button
              onClick={() => setIsOpen(!isOpen)}
              className="p-2 rounded-lg text-zinc-700 hover:text-black hover:bg-zinc-100 focus:outline-none"
              aria-label="Toggle menu"
            >
              {isOpen ? <X className="w-6 h-6" /> : <Menu className="w-6 h-6" />}
            </button>
          </div>
        </div>
      </div>

      {/* Mobile menu modal */}
      {isOpen && (
        <div className="md:hidden border-t border-zinc-200 bg-white px-4 pt-3 pb-6 space-y-3 shadow-xl">
          {navLinks.map((link) => (
            <a
              key={link.label}
              href={link.path}
              onClick={() => setIsOpen(false)}
              className="block px-3 py-2.5 rounded-lg text-base font-semibold text-zinc-700 hover:bg-zinc-100 hover:text-black"
            >
              {link.label}
            </a>
          ))}
          <div className="pt-4 border-t border-zinc-100 space-y-2">
            <a
              href="#services"
              onClick={() => setIsOpen(false)}
              className="flex items-center justify-center gap-2 w-full py-3 rounded-xl bg-erea-yellow text-erea-black font-extrabold text-sm"
            >
              <span>Réserver un soin</span>
              <ArrowRight className="w-4 h-4" />
            </a>
            <a
              href="#devenir-pro"
              onClick={() => setIsOpen(false)}
              className="flex items-center justify-center gap-2 w-full py-3 rounded-xl bg-zinc-900 text-white font-bold text-sm"
            >
              <span>Rejoindre en tant que Pro</span>
            </a>
          </div>
        </div>
      )}
    </header>
  );
}
