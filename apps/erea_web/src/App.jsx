import React, { useEffect, useState } from 'react';
import { Routes, Route, useLocation, useNavigate } from 'react-router-dom';
import Navbar from './components/Navbar';
import Footer from './components/Footer';
import HomePage from './pages/HomePage';
import CguPage from './pages/CguPage';
import PrivacyPage from './pages/PrivacyPage';
import LegalPage from './pages/LegalPage';
import ContactPage from './pages/ContactPage';
import DeleteAccountPage from './pages/DeleteAccountPage';
import ProPortalPage from './pages/ProPortalPage';
import ProSignupPage from './pages/ProSignupPage';
import { clearSignupFlag } from './lib/inscription.js';
import { resumesSignup, supabase } from './lib/supabase.js';

function ScrollManager() {
  const { pathname, hash } = useLocation();

  useEffect(() => {
    if (hash) {
      const timer = window.setTimeout(() => {
        const target = document.querySelector(hash);
        if (target) target.scrollIntoView({ behavior: 'smooth', block: 'start' });
      }, 80);
      return () => window.clearTimeout(timer);
    }
    window.scrollTo({ top: 0, left: 0, behavior: 'auto' });
    return undefined;
  }, [pathname, hash]);

  return null;
}

/* Retour de Google vers l'inscription Pro : on attend que la session soit lue
   dans l'adresse avant de changer de page. */
function SignupReturn() {
  const navigate = useNavigate();

  useEffect(() => {
    let active = true;
    const finish = (session) => {
      if (!active) return;
      clearSignupFlag(window.localStorage);
      navigate('/inscription-pro', { replace: true, state: { authFailed: !session } });
    };
    if (!supabase) { finish(null); return undefined; }
    supabase.auth.getSession()
      .then(({ data }) => finish(data.session))
      .catch(() => finish(null));
    return () => { active = false; };
  }, [navigate]);

  return (
    <main className="grid min-h-[100svh] place-items-center bg-[#F6F5F1]" aria-busy="true">
      <p className="text-sm text-erea-muted">Connexion en cours…</p>
    </main>
  );
}

export default function App() {
  const location = useLocation();
  const [returning, setReturning] = useState(resumesSignup);
  const onSignup = location.pathname.startsWith('/inscription-pro');
  const isProPortal = onSignup || location.pathname.startsWith('/espace-pro');

  useEffect(() => { if (onSignup) setReturning(false); }, [onSignup]);

  // Jamais l'espace Pro entre-temps : il déconnecte les comptes pas encore pros.
  if (returning && !onSignup) return <SignupReturn />;

  return (
    <div className="flex min-h-screen flex-col bg-erea-paper text-erea-body">
      <a
        href="#contenu"
        className="sr-only focus:not-sr-only focus:absolute focus:left-4 focus:top-4 focus:z-[60] focus:rounded-lg focus:bg-erea-ink focus:px-4 focus:py-2 focus:text-sm focus:font-semibold focus:text-white"
      >
        Aller au contenu
      </a>
      <ScrollManager />
      {!isProPortal ? <Navbar /> : null}
      <div id="contenu" className="flex-1">
        <Routes>
          <Route path="/" element={<HomePage />} />
          <Route path="/espace-pro" element={<ProPortalPage />} />
          <Route path="/inscription-pro" element={<ProSignupPage />} />
          <Route path="/cgu" element={<CguPage />} />
          <Route path="/conditions" element={<CguPage />} />
          <Route path="/confidentialite" element={<PrivacyPage />} />
          <Route path="/politique-de-confidentialite" element={<PrivacyPage />} />
          <Route path="/privacy" element={<PrivacyPage />} />
          <Route path="/mentions-legales" element={<LegalPage />} />
          <Route path="/legal" element={<LegalPage />} />
          <Route path="/contact" element={<ContactPage />} />
          <Route path="/delete-account" element={<DeleteAccountPage />} />
          <Route path="*" element={<HomePage />} />
        </Routes>
      </div>
      {!isProPortal ? <Footer /> : null}
    </div>
  );
}
