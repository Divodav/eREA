import React, { useEffect, useState } from 'react';
import { Link, useLocation } from 'react-router-dom';
import { ArrowRight, Menu, Smartphone, X } from 'lucide-react';

const LINKS = [
  { label: 'Prestations', to: '/#services' },
  { label: 'Fonctionnement', to: '/#comment-ca-marche' },
  { label: 'Couverture', to: '/#couverture' },
  { label: 'Devenir pro', to: '/#devenir-pro' },
  { label: 'FAQ', to: '/#faq' },
];

export default function Navbar() {
  const [open, setOpen] = useState(false);
  const [scrolled, setScrolled] = useState(false);
  const location = useLocation();

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 8);
    onScroll();
    window.addEventListener('scroll', onScroll, { passive: true });
    return () => window.removeEventListener('scroll', onScroll);
  }, []);

  useEffect(() => {
    setOpen(false);
  }, [location.pathname, location.hash]);

  useEffect(() => {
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
        <div className="flex h-[74px] items-center justify-between gap-6">
          <Link to="/" aria-label="eREA — Accueil" className="flex items-center">
            <img
              src="/logo.png"
              alt="eREA — Votre style, en un clic."
              className="h-12 w-auto object-contain"
            />
          </Link>

          <nav aria-label="Navigation principale" className="hidden items-center gap-8 lg:flex">
            {LINKS.map((link) => (
              <Link
                key={link.to}
                to={link.to}
                className="group relative py-2 text-[0.8125rem] font-medium text-erea-body transition-colors hover:text-erea-ink"
              >
                {link.label}
                <span className="absolute inset-x-0 -bottom-0.5 h-px origin-left scale-x-0 bg-erea-ink transition-transform duration-300 ease-cubic group-hover:scale-x-100" />
              </Link>
            ))}
          </nav>

          <div className="hidden items-center gap-3 lg:flex">
            <Link
              to="/#telecharger"
              className="inline-flex items-center gap-2 rounded-lg px-3 py-2 text-[0.8125rem] font-medium text-erea-muted transition-colors hover:text-erea-ink"
            >
              <Smartphone className="h-4 w-4" aria-hidden="true" />
              Application
            </Link>
            <Link to="/#services" className="btn btn-primary btn-sm">
              Voir les services
              <ArrowRight className="h-4 w-4" aria-hidden="true" />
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
              {LINKS.map((link, index) => (
                <Link
                  key={link.to}
                  to={link.to}
                  className="flex items-baseline justify-between gap-4 py-4"
                >
                  <span className="font-display text-xl font-bold text-erea-ink">{link.label}</span>
                  <span className="text-[11px] font-semibold tabular-nums text-erea-muted">
                    0{index + 1}
                  </span>
                </Link>
              ))}
            </nav>
            <div className="mt-6 grid gap-3">
              <Link to="/#services" className="btn btn-primary w-full">
                Voir les services
                <ArrowRight className="h-4 w-4" aria-hidden="true" />
              </Link>
              <Link to="/#devenir-pro" className="btn btn-outline w-full">
                Devenir artisan eREA Pro
              </Link>
              <div className="flex items-center justify-between gap-4 pt-3 text-xs text-erea-muted">
                <Link to="/contact" className="hover:text-erea-ink">
                  Contact
                </Link>
                <Link to="/contact" className="hover:text-erea-ink">
                  Contact
                </Link>
                <Link to="/cgu" className="hover:text-erea-ink">
                  CGU
                </Link>
              </div>
            </div>
          </div>
        </div>
      ) : null}
    </header>
  );
}
