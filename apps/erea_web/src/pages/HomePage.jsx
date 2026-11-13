import React from 'react';
import HeroSection from '../components/HeroSection';
import ServicesSection from '../components/ServicesSection';
import HowItWorksSection from '../components/HowItWorksSection';
import KinshasaCoverageSection from '../components/KinshasaCoverageSection';
import ProBannerSection from '../components/ProBannerSection';
import DownloadSection from '../components/DownloadSection';
import FaqSection from '../components/FaqSection';
import ClosingCtaSection from '../components/ClosingCtaSection';

export default function HomePage() {
  return (
    <main>
      <HeroSection />
      <ServicesSection />
      <HowItWorksSection />
      <KinshasaCoverageSection />
      <ProBannerSection />
      <DownloadSection />
      <FaqSection />
      <ClosingCtaSection />
    </main>
  );
}
