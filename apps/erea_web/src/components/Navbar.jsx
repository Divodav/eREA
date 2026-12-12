import React, { useState } from 'react';
import { Link, useLocation } from 'react-router-dom';
import { ArrowRight, Menu, X } from 'lucide-react';

const LINKS = [
  { label: 'Prestations prévues', href: '#services' },
  { label: 'Fonctionnement', href: '#comment-ca-marche' },
  { label: 'Devenir artisan', href: '#devenir-pro' },
];

export default function Navbar() {
  const [open, setOpen] = useState(false);
  const [scrolled, setScrolled] = useState(false);
  const location = useLocation();

  React.useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 8);
    onScroll();
    window.addEventListener('scroll', onScroll, { passive: true });
    return () => window.removeEventListener('scroll', onScroll);
  }, []);

  React.useEffect(() => {
    setOpen(false);
  }, [location.pathname, location.hash]);

  React.useEffect(() => {
    if (!open) return undefined;
    const previous = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    const onKey = (event) => {
      if (event.key === 'Escape') setOpen(false);
    };
    document.addEventListener('keydown', onKey);
    return () => {
      document.body.style.overflow = previous;
      document.removeEventListener('keydown', onKey);
    };
  }, [open]);

  return (
    <header
      className={`sticky top-0 z-50 border-b transition-colors duration-300 ${
        scrolled || open
          ? 'border-erea-line bg-white'
          : 'border-transparent bg-erea-paper/90 backdrop-blur-md'
      }`}
    >
      <div className="shell">
        <div className="flex h-[76px] items-center justify-between gap-6">
          <Link to="/" aria-label="eREA — Accueil" className="flex items-center">
            <img
              src="/logo.png"
              alt="eREA — Votre style, en un clic."
              className="h-12 w-auto object-contain"
            />
          </Link>

          <nav aria-label="Navigation principale" className="hidden items-center gap-9 lg:flex">
            {LINKS.map((link) => (
              <Link
                key={link.href}
                to={`/${link.href}`}
                className="group relative py-2 text-[0.8125rem] font-medium text-erea-body transition-colors hover:text-erea-ink"
              >
                {link.label}
                <span className="absolute inset-x-0 -bottom-0.5 h-px origin-left scale-x-0 bg-erea-ink transition-transform duration-300 ease-cubic group-hover:scale-x-100" />
              </Link>
            ))}
          </nav>

          <div className="hidden items-center gap-4 lg:flex">
            <Link to="/espace-pro" className="text-[0.8125rem] font-semibold text-erea-body transition-colors hover:text-erea-ink">
              Espace Pro
            </Link>
            <Link to="/#services" className="btn btn-dark btn-sm">
              Découvrir
              <ArrowRight className="h-3.5 w-3.5" aria-hidden="true" />
            </Link>
          </div>

          <button
            type="button"
            onClick={() => setOpen((value) => !value)}
            aria-expanded={open}
            aria-controls="menu-mobile"
            aria-label={open ? 'Fermer le menu' : 'Ouvrir le menu'}
            className="inline-flex h-11 w-11 items-center justify-center rounded-lg border border-erea-line text-erea-ink lg:hidden"
          >
            {open ? <X className="h-5 w-5" /> : <Menu className="h-5 w-5" />}
          </button>
        </div>
      </div>

      {open ? (
        <div id="menu-mobile" className="lg:hidden">
          <div className="shell pb-8 pt-2">
            <nav aria-label="Navigation mobile" className="divide-y divide-erea-line border-y border-erea-line">
              {LINKS.map((link) => (
                <Link
                  key={link.href}
                  to={`/${link.href}`}
                  className="block py-4 font-display text-xl font-bold text-erea-ink"
                >
                  {link.label}
                </Link>
              ))}
            </nav>
            <Link to="/#services" className="btn btn-dark mt-6 w-full">
              Voir les prestations prévues
              <ArrowRight className="h-4 w-4" aria-hidden="true" />
            </Link>
            <Link to="/espace-pro" className="mt-4 block rounded-lg border border-erea-line px-4 py-3 text-center text-sm font-semibold text-erea-ink">
              Espace Pro sécurisé
            </Link>
          </div>
        </div>
      ) : null}
    </header>
  );
}
