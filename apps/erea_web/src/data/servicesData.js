export const SERVICES_CATEGORIES = [
  { id: 'all', label: 'Tous les soins' },
  { id: 'hair', label: 'Coiffure & Tresses' },
  { id: 'barber', label: 'Barbier & Soins Homme' },
  { id: 'nails', label: 'Onglerie & Manucure' },
  { id: 'makeup', label: 'Maquillage & Regard' },
  { id: 'massage', label: 'Massage & Bien-être' },
];

export const FEATURED_SERVICES = [
  {
    id: 'coiffure_homme',
    category: 'barber',
    title: 'Coupe Barbier & Dégradé Kin',
    duration: '35 min',
    priceCdf: 15000,
    priceUsd: 5.5,
    tag: 'Populaire',
    description: 'Tonte de précision, contour rasoir traditionnel, serviette tiède et soin après-rasage apaisant.',
    modalities: ['Domicile', 'En Salon']
  },
  {
    id: 'tresses_nattes',
    category: 'hair',
    title: 'Tresses Afro & Nattes Collées',
    duration: '90 min',
    priceCdf: 35000,
    priceUsd: 12.5,
    tag: 'Coup de Cœur',
    description: 'Tresses protectrices modernes (Knotless, Goddess braids, nattes artistiques) avec finition brillante.',
    modalities: ['Domicile', 'En Salon']
  },
  {
    id: 'manucure_gel',
    category: 'nails',
    title: 'Manucure & Pose Gel UV',
    duration: '50 min',
    priceCdf: 22000,
    priceUsd: 8.0,
    tag: 'Express',
    description: 'Soin des cuticules, limage, pose vernis semi-permanent ou capsule gel avec motif au choix.',
    modalities: ['Domicile', 'En Salon']
  },
  {
    id: 'maquillage_soiree',
    category: 'makeup',
    title: 'Maquillage Glamour & Mariage',
    duration: '60 min',
    priceCdf: 45000,
    priceUsd: 16.0,
    tag: 'Prestige',
    description: 'Teint parfait résistant au climat tropical, contouring délicat, faux-cils haute tenue et fixateur.',
    modalities: ['Domicile']
  },
  {
    id: 'brushing_soin',
    category: 'hair',
    title: 'Soin Hydratant & Brushing Soyeux',
    duration: '60 min',
    priceCdf: 28000,
    priceUsd: 10.0,
    tag: 'Nouveau',
    description: 'Bain d’huiles naturelles (Karité/Avocat), massage crânien stimulant et lissage professionnel thermo-protecteur.',
    modalities: ['Domicile', 'En Salon']
  },
  {
    id: 'massage_relaxant',
    category: 'massage',
    title: 'Massage Relaxant aux Huiles Essentielles',
    duration: '60 min',
    priceCdf: 55000,
    priceUsd: 20.0,
    tag: 'Détente VIP',
    description: 'Massage californien relaxant pour dissiper les tensions musculaires et le stress de la ville.',
    modalities: ['Domicile']
  }
];
