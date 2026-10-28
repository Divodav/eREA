---
name: Kinshasa Beauty Craft
colors:
  surface: '#131313'
  surface-dim: '#131313'
  surface-bright: '#3a3939'
  surface-container-lowest: '#0e0e0e'
  surface-container-low: '#1c1b1b'
  surface-container: '#201f1f'
  surface-container-high: '#2a2a2a'
  surface-container-highest: '#353534'
  on-surface: '#e5e2e1'
  on-surface-variant: '#d3c5ab'
  inverse-surface: '#e5e2e1'
  inverse-on-surface: '#313030'
  outline: '#9c8f78'
  outline-variant: '#4f4632'
  surface-tint: '#f7be00'
  primary: '#ffe6b3'
  on-primary: '#3f2e00'
  primary-container: '#ffc400'
  on-primary-container: '#6d5300'
  inverse-primary: '#775a00'
  secondary: '#4edea3'
  on-secondary: '#003824'
  secondary-container: '#00a572'
  on-secondary-container: '#00311f'
  tertiary: '#e2e9ff'
  on-tertiary: '#002e6a'
  tertiary-container: '#b8cdff'
  on-tertiary-container: '#0053b4'
  error: '#ffb4ab'
  on-error: '#690005'
  error-container: '#93000a'
  on-error-container: '#ffdad6'
  primary-fixed: '#ffdf99'
  primary-fixed-dim: '#f7be00'
  on-primary-fixed: '#251a00'
  on-primary-fixed-variant: '#5a4300'
  secondary-fixed: '#6ffbbe'
  secondary-fixed-dim: '#4edea3'
  on-secondary-fixed: '#002113'
  on-secondary-fixed-variant: '#005236'
  tertiary-fixed: '#d8e2ff'
  tertiary-fixed-dim: '#adc6ff'
  on-tertiary-fixed: '#001a42'
  on-tertiary-fixed-variant: '#004395'
  background: '#131313'
  on-background: '#e5e2e1'
  surface-variant: '#353534'
typography:
  headline-xl:
    fontFamily: Montserrat
    fontSize: 36px
    fontWeight: '800'
    lineHeight: 44px
  headline-xl-mobile:
    fontFamily: Montserrat
    fontSize: 28px
    fontWeight: '800'
    lineHeight: 34px
  headline-lg:
    fontFamily: Montserrat
    fontSize: 28px
    fontWeight: '700'
    lineHeight: 36px
  headline-lg-mobile:
    fontFamily: Montserrat
    fontSize: 22px
    fontWeight: '700'
    lineHeight: 28px
  headline-md:
    fontFamily: Montserrat
    fontSize: 20px
    fontWeight: '700'
    lineHeight: 26px
  title-md:
    fontFamily: Montserrat
    fontSize: 16px
    fontWeight: '600'
    lineHeight: 22px
  body-lg:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  body-md:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
  body-sm:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '400'
    lineHeight: 16px
  currency-display:
    fontFamily: Inter
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 38px
  currency-display-mobile:
    fontFamily: Inter
    fontSize: 26px
    fontWeight: '700'
    lineHeight: 32px
  label-lg:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 18px
  label-md:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
  label-sm:
    fontFamily: Inter
    fontSize: 10px
    fontWeight: '600'
    lineHeight: 14px
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 1rem
  margin: 1rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2rem
---

## Brand & Style

The design system is engineered for independent beauty professionals and grooming artisans across Kinshasa—barbers, braiders, nail technicians, and makeup artists. It embodies dynamic mastery, entrepreneurial pride, and relentless utility under challenging on-the-ground conditions (outdoor glare, variable connectivity, and one-handed operation while working).

The visual aesthetic balances high-contrast functional minimalism with an assertive, modern dark-mode palette. Deep charcoal and obsidian tones provide an intimate, battery-conserving backdrop that makes operational states pop immediately. Vibrant gold brings dignity, precision, and economic achievement to the forefront. Micro-interactions are tactile, affirmative, and unambiguous, providing beauty entrepreneurs with the clarity and executive speed required during intense working days.

## Colors

The system is strictly dark-first to maximize battery conservation on mobile OLED screens and provide high contrast under direct sunlight.

- **Primary (`#FFC400`)**: Golden Amber. Dedicated exclusively to primary calls to action, high-level confirmations, wallet cashouts, and priority booking triggers. Text overlaid on this color must strictly be `#111111` for maximal WCAG AAA legibility.
- **Secondary (`#10B981`)**: Emerald Success. Anchors live statuses, WhatsApp integrations, confirmed earnings, and online operational switches.
- **Tertiary (`#3B82F6`)**: Signal Blue. Utilized for navigational indicators, client location pins, and active informational notices.
- **Alert / Destructive (`#EF4444`)**: Ruby Alert. Flags urgent disputes, service cancellations, low float/balances, and emergency stops.
- **Surface Scale**:
  - Base background: `#111111`
  - Container / Card default: `#1A1A1A`
  - Elevated surfaces / Bottom sheets / Modals: `#222222`
  - Structural strokes and dividers: `#333333`
  - Primary text: `#F9FAFB`
  - Muted secondary text: `#9CA3AF`

## Typography

Typography establishes an energetic cadence between Montserrat's confident geometric forms and Inter's hyper-legible neutrality.

- **Montserrat (Headings & Metrics)**: Used exclusively for display headers, operational titles, and key stat summaries. It projects boldness and professional authority.
- **Inter (Body, Financial Figures & Labels)**: Assigned to all narrative content, forms, transactional lists, and monetary values (`CDF` / `USD`). Inter's tabular figures ensure currency amounts align vertically without visual jumping across transaction ledgers.

## Layout & Spacing

The layout is built around a mobile-first 4-column fluid grid system, adapting to an 8-column format on tablets. The interface respects bottom "thumb zones" to ensure single-handed ergonomics while an artisan is working with tools or greeting clients.

- **Breakpoints**:
  - Mobile: `< 600px` (4 columns, `16px` margins, `16px` gutters).
  - Tablet/Landscape: `≥ 600px` (8 columns, `24px` margins, `20px` gutters).
- **Thumb Zone Design**: Primary action buttons and status toggles are anchored within the bottom 120px safe area of the screen.
- **Vertical Rhythm**: Layout components adhere to an 8pt spatial cadence (`0.5rem`, `1rem`, `1.5rem`, `2rem`), preventing dense clutter and guaranteeing generous hit targets (minimum `48px` height for all interactive elements).

## Elevation & Depth

In keeping with the dark-first utility aesthetic, the design system minimizes blurry ambient drop shadows, which wash out on budget mobile screens under daylight. Instead, visual hierarchy is achieved via **Tonal Surface Layering** and **Crisp Structural Borders**:

1. **Canvas (Level 0)**: `#111111` — The foundational backdrop for screen viewports.
2. **Surface Containers (Level 1)**: `#1A1A1A` — Used for service cards, booking items, and feed modules. Outlined with a fine `1px` solid border in `#333333`.
3. **Elevated Drawers & Bottom Sheets (Level 2)**: `#222222` — Positioned directly above content layers, utilizing a hairline top border (`1px` `#333333`) and an optional subtle directional shadow: `0px -4px 16px rgba(0, 0, 0, 0.45)`.
4. **Floating Action Trigger**: Level 2 containers hosting the main CTA feature an ambient glow ring (`0px 0px 16px rgba(255, 196, 0, 0.15)`) when action is urgently pending.

## Shapes

The design uses balanced, rounded corner geometry to maintain an approachable, contemporary feel without appearing whimsical:

- **Standard Cards & Bottom Sheets**: `rounded-xl` (`1rem` / `16px`) for clean framing of services and metrics.
- **Large Presentation Cards & Modals**: `rounded-2xl` (`1.5rem` / `24px`) for appointment summary sheets, payment receipts, and profile hero cards.
- **Inputs & Interactive Controls**: `0.75rem` (`12px`) for field boundaries and segmented toggles.
- **Status Indicators & Micro Chips**: Full pill roundedness (`9999px`) to emphasize ongoing live activity, badges, and quick filters.

## Components

### Buttons
- **Primary Action (Golden Push)**: Fixed height `52px` (minimum `48px`), background `#FFC400`, label `#111111` in Inter SemiBold (`14px`). Border-radius: `12px` or full bottom sheet span.
- **Secondary (Outline & Ghost)**: Height `48px`, background `transparent`, border `1px solid #333333`, label `#F9FAFB`.
- **WhatsApp Direct Action**: Height `48px`, background `#10B981`, label `#FFFFFF`, paired with brand icon.
- **Critical / Reject**: Height `48px`, background `rgba(239, 68, 68, 0.12)`, border `1px solid #EF4444`, label `#EF4444`.

### Cards & Appointment Modules
- Backing surface: `#1A1A1A`, border: `1px solid #333333`, radius: `16px`, padding: `16px`.
- Structure:
  - Header row: Client name in Montserrat (`title-md`) + Status pill badge.
  - Body: Service name, time remaining, address with a direct map trigger icon.
  - Footer: Bottom-aligned action strip with direct WhatsApp/Call and Accept/Start buttons.

### Chips & Status Badges
- **Live / Online Badge**: Surface `rgba(16, 185, 129, 0.15)`, text `#10B981`, border `1px solid rgba(16, 185, 129, 0.3)`. Includes a pulsating 6px green indicator dot.
- **Category Filter Chips**: Height `36px`, background `#222222`, border `1px solid #333333`, active state flips border and text to `#FFC400`.

### Form Fields & Inputs
- Background `#1A1A1A`, height `52px`, radius `12px`, border `1px solid #333333`.
- Placeholder text in `#9CA3AF`. On focus: border shifts cleanly to `#FFC400` with zero glow to preserve visual sharpness.
- Currency entry fields: Right-aligned currency label (`CDF` / `USD`), font size `26px` Inter SemiBold for rapid financial entry.

### Bottom Sticky CTA Bar
- Anchored to bottom screen edges, background `#1A1A1A`, top border `1px solid #333333`.
- Internal padding: `12px 16px env(safe-area-inset-bottom) 16px`. Houses full-width single-tap actions for acceptance, completion, and payment validation.