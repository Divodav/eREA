import React from 'react';
import HeroSection from '../components/HeroSection';
import ServicesSection from '../components/ServicesSection';
import HowItWorksSection from '../components/HowItWorksSection';
import ProBannerSection from '../components/ProBannerSection';
import DownloadSection from '../components/DownloadSection';

export default function HomePage() {
  return (
    <main>
      <HeroSection />
      <ServicesSection />
      <HowItWorksSection />
      <ProBannerSection />
      <DownloadSection />
    </main>
  );
}
