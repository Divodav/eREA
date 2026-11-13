import React, { useEffect } from 'react';
import { Routes, Route, useLocation } from 'react-router-dom';
import Navbar from './components/Navbar';
import Footer from './components/Footer';
import HomePage from './pages/HomePage';
import PreviewInfoPage from './pages/PreviewInfoPage';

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

export default function App() {
  return (
    <div className="flex min-h-screen flex-col bg-erea-paper text-erea-body">
      <div className="bg-erea-ink px-4 py-2 text-center text-xs font-semibold text-white">
        Prévisualisation — les applications et les coordonnées publiques sont en préparation.
      </div>
      <a
        href="#contenu"
        className="sr-only focus:not-sr-only focus:absolute focus:left-4 focus:top-4 focus:z-[60] focus:rounded-lg focus:bg-erea-ink focus:px-4 focus:py-2 focus:text-sm focus:font-semibold focus:text-white"
      >
        Aller au contenu
      </a>
      <ScrollManager />
      <Navbar />
      <div id="contenu" className="flex-1">
        <Routes>
          <Route path="/" element={<HomePage />} />
          <Route path="/cgu" element={<PreviewInfoPage type="legal" />} />
          <Route path="/confidentialite" element={<PreviewInfoPage type="legal" />} />
          <Route path="/mentions-legales" element={<PreviewInfoPage type="legal" />} />
          <Route path="/contact" element={<PreviewInfoPage type="contact" />} />
          <Route path="*" element={<HomePage />} />
        </Routes>
      </div>
      <Footer />
    </div>
  );
}
