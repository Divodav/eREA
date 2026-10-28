---
name: Atelier Éclat
colors:
  surface: '#f9f9ff'
  surface-dim: '#d3daea'
  surface-bright: '#f9f9ff'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f0f3ff'
  surface-container: '#e7eefe'
  surface-container-high: '#e2e8f8'
  surface-container-highest: '#dce2f3'
  on-surface: '#151c27'
  on-surface-variant: '#4f4632'
  inverse-surface: '#2a313d'
  inverse-on-surface: '#ebf1ff'
  outline: '#81765f'
  outline-variant: '#d3c5ab'
  surface-tint: '#775a00'
  primary: '#775a00'
  on-primary: '#ffffff'
  primary-container: '#ffc400'
  on-primary-container: '#6d5300'
  inverse-primary: '#f7be00'
  secondary: '#5f5e5e'
  on-secondary: '#ffffff'
  secondary-container: '#e5e2e1'
  on-secondary-container: '#656464'
  tertiary: '#5d5e60'
  on-tertiary: '#ffffff'
  tertiary-container: '#ccccce'
  on-tertiary-container: '#555658'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#ffdf99'
  primary-fixed-dim: '#f7be00'
  on-primary-fixed: '#251a00'
  on-primary-fixed-variant: '#5a4300'
  secondary-fixed: '#e5e2e1'
  secondary-fixed-dim: '#c8c6c5'
  on-secondary-fixed: '#1c1b1b'
  on-secondary-fixed-variant: '#474646'
  tertiary-fixed: '#e2e2e4'
  tertiary-fixed-dim: '#c6c6c8'
  on-tertiary-fixed: '#1a1c1d'
  on-tertiary-fixed-variant: '#454749'
  background: '#f9f9ff'
  on-background: '#151c27'
  surface-variant: '#dce2f3'
typography:
  headline-xl:
    fontFamily: Montserrat
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 40px
  headline-xl-mobile:
    fontFamily: Montserrat
    fontSize: 26px
    fontWeight: '700'
    lineHeight: 34px
  headline-lg:
    fontFamily: Montserrat
    fontSize: 24px
    fontWeight: '700'
    lineHeight: 32px
  headline-lg-mobile:
    fontFamily: Montserrat
    fontSize: 20px
    fontWeight: '600'
    lineHeight: 28px
  headline-md:
    fontFamily: Montserrat
    fontSize: 18px
    fontWeight: '600'
    lineHeight: 24px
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
  label-lg:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 20px
  label-md:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '500'
    lineHeight: 16px
  label-sm:
    fontFamily: Inter
    fontSize: 11px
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
  margin: 1.25rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2rem
---

## Brand & Style

The design system establishes a high-contrast, editorial beauty aesthetic tailored for premium on-demand grooming and aesthetic services (barbering, nails, and makeup artistry). The visual direction fuses modern minimalism with tactile luxury: clean white canvases, deep obsidian typography, and high-energy goldenrod accents.

### Personality & Tone
- **Curated & Prestigious:** Evoking high-end salons, precision tools, and editorial beauty magazines.
- **Dynamic & Frictionless:** Ultra-responsive interactions optimized for single-thumb mobile booking and immediate service scheduling.
- **Confident & Modern:** Heavy contrasts strip away visual clutter, highlighting craftsman profiles, service tiers, and portfolios.

### Aesthetic Foundation
The interface leverages a pure, luminous base paired with strict geometric structure, ultra-soft diffused ambient shadows, and pill/rounded card contours. Micro-interactions should feel snappy, elastic, and deliberate.

## Colors

The palette is engineered around high functional contrast to facilitate rapid outdoor and indoor legibility on mobile devices.

### Roles & Semantic Application
- **Primary Accent (`#FFC400`):** Reserved strictly for primary call-to-actions, active reservation states, live geo-tracking pins, and high-priority micro-badges. When paired with text, always use obsidian `#111111` for accessible contrast.
- **Deep Obsidian (`#111111`):** The primary structural color for prominent headers, icons, high-emphasis text, and dark tactile action buttons (secondary CTAs).
- **Surfaces & Canvases:**
  - Base Screen Background: `#F9F9FA`
  - Elevated Cards, Sheets, & Containers: `#FFFFFF`
  - Subtle Neutral Fill / Inactive Toggles: `#F0F0F2`
  - Hairline Boundaries & Dividers: `#E5E7EB`
- **Secondary / Supporting Text (`#6B7280`):** Used for metadata, category labels, timestamps, and input placeholders.
- **Status Accents:**
  - Success: `#10B981` (Confirmed bookings, provider arrived)
  - Warning: `#F59E0B` (Expiring slots, delayed status)
  - Critical / Error: `#EF4444` (Cancellations, payment alerts)
  - Informational: `#3B82F6` (Service notes, navigation updates)

## Typography

Typography pairs the structural, architectural weight of **Montserrat** with the neutral, ergonomic legibility of **Inter**.

### Hierarchy & Usage
- **Headings (Montserrat):** Used for service categories, artist names, pricing totals, and screen titles. The bold geometric rhythm provides editorial confidence.
- **Interface & Text (Inter):** Drives data density, service descriptions, durations, and system inputs.
- **Letter Spacing:** Apply `-0.01em` to Montserrat display titles above 20px for a refined editorial lockup; maintain `0` or `+0.01em` on Inter body levels for rapid mobile reading.

## Layout & Spacing

Designed for mobile viewports (390px to 414px), following an 8dp vertical baseline grid with 4dp fractional alignment for micro-elements.

### Layout Philosophy
- **Screen Margins:** 20px (`1.25rem`) standard lateral padding ensures comfortable edge spacing on modern bezel-less screens; drops to 16px (`1rem`) on smaller devices (<375px).
- **Gutters:** 16px (`1rem`) horizontal separation between multi-column cards (e.g., side-by-side stylist cards or time slots).
- **Safe Area & Thumb Zone:** All primary booking actions, confirmations, and step progressions must anchor within a fixed bottom action shelf, respecting the device's bottom safe-area insets.

## Elevation & Depth

Visual depth is achieved through high-luminance tonal layering accented by ultra-diffuse ambient drop shadows. Avoid aggressive, dark, or sharp drop shadows.

### Elevation Hierarchy
- **Level 0 (Flat Canvas):** Screen background (`#F9F9FA`). No elevation.
- **Level 1 (Structural Cards & Inputs):** Background `#FFFFFF` with a 1px solid hairline border (`#E5E7EB`). Subtle shadow: `0px 2px 8px rgba(17, 17, 17, 0.04)`.
- **Level 2 (Interactive Cards & Floating Pills):** Background `#FFFFFF`. Shadow: `0px 8px 24px rgba(17, 17, 17, 0.06)`, `0px 2px 6px rgba(17, 17, 17, 0.02)`.
- **Level 3 (Modal Sheets & Sticky Action Bar):** Background `#FFFFFF` with top border highlight. Shadow: `0px -8px 32px rgba(17, 17, 17, 0.08)`.

## Shapes

The shape system employs generous, organic rounding to communicate hospitality, approachability, and modern elegance.

### Corner Radius Mapping
- **Buttons, Text Inputs, and Dropdowns:** 12px radius (`rounded-xl`).
- **Standard Cards, Service Tiles, and Dialogue Boxes:** 16px radius (`rounded-2xl`).
- **Bottom Sheets, Master Floating Containers, and Large Modals:** 24px radius (`rounded-3xl`) applied to top corners.
- **Tags, Filter Chips, Badges, and Avatars:** Fully circular or pill-shaped (`9999px`).

## Components

### Buttons & Interactive Controls
- **Primary CTA:** Background `#FFC400`, text `#111111` (Montserrat SemiBold, 15px), minimum height 48px (preferred 54px for primary checkout actions), corner radius 12px. Active press state scales down to `0.98` with subtle brightness reduction.
- **Secondary Button:** Deep Obsidian `#111111` background with white text, or clean white container with `#111111` text and 1px border in `#E5E7EB`.
- **Touch Target:** Strict minimum of 48x48px for all tap areas including bookmark icons, close triggers, and calendar day chips.

### Chips & Filters
- **Inactive:** `#FFFFFF` background, `#6B7280` text, 1px `#E5E7EB` border, 36px height, rounded-full.
- **Active:** `#111111` background, `#FFFFFF` text, no border; or `#FFC400` background with `#111111` text for critical filters.

### Input Fields
- Height 52px, 12px corner radius, `#FFFFFF` fill, 1px `#E5E7EB` border.
- Floating or persistent small labels in `#6B7280` (Inter Medium 12px).
- Focus state switches border to `#111111` with a 1px ring; errors transition border to `#EF4444`.

### Service & Artisan Cards
- White `#FFFFFF` surface, 16px radius, subtle hairline border, and Level 1 elevation.
- Media elements (barber portfolios, nail art galleries) should use a 1:1 or 4:5 aspect ratio with 12px inner corner rounding.
- Explicit price tags styled in Montserrat 16px Bold, right-aligned to service name.

### Checkboxes & Radios
- Radios: Circular 22px, `#111111` stroke on selection with a solid `#FFC400` inner center dot.
- Checkboxes: 20px box, 6px radius. Selected state uses `#111111` fill with a sharp white check icon.

### Bottom Booking Sheet
- Fixed to mobile viewport bottom, anchored with 24px top radius.
- Includes a 36x4px drag handle centered at the top in `#E5E7EB`.
- Contains total sum breakdown and persistent primary booking CTA.