---
name: FindIt Kaliabang
colors:
  surface: '#FFFFFF'
  surface-dim: '#d0daf2'
  surface-bright: '#f9f9ff'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f0f3ff'
  surface-container: '#e8eeff'
  surface-container-high: '#dfe8ff'
  surface-container-highest: '#d9e3fb'
  on-surface: '#111c2d'
  on-surface-variant: '#434653'
  inverse-surface: '#273143'
  inverse-on-surface: '#ecf0ff'
  outline: '#737685'
  outline-variant: '#c3c6d5'
  surface-tint: '#2457c5'
  primary: '#003fa4'
  on-primary: '#ffffff'
  primary-container: '#2457c5'
  on-primary-container: '#ccd7ff'
  inverse-primary: '#b3c5ff'
  secondary: '#00696c'
  on-secondary: '#ffffff'
  secondary-container: '#E3F7F7'
  on-secondary-container: '#006e71'
  tertiary: '#1f4195'
  on-tertiary: '#ffffff'
  tertiary-container: '#3b5aae'
  on-tertiary-container: '#ced7ff'
  error: '#D14343'
  on-error: '#ffffff'
  error-container: '#FDECEC'
  on-error-container: '#93000a'
  primary-fixed: '#dbe1ff'
  primary-fixed-dim: '#b3c5ff'
  on-primary-fixed: '#001849'
  on-primary-fixed-variant: '#003fa5'
  secondary-fixed: '#83f4f8'
  secondary-fixed-dim: '#65d7db'
  on-secondary-fixed: '#002021'
  on-secondary-fixed-variant: '#004f52'
  tertiary-fixed: '#dbe1ff'
  tertiary-fixed-dim: '#b4c5ff'
  on-tertiary-fixed: '#00174b'
  on-tertiary-fixed-variant: '#1f4195'
  background: '#F7F8FA'
  on-background: '#111c2d'
  surface-variant: '#d9e3fb'
  text-primary: '#172033'
  text-secondary: '#667085'
  border: '#E6E9EF'
  success: '#168A55'
  warning: '#D98A16'
  success-container: '#E7F6EE'
  warning-container: '#FEF4E6'
  info-container: '#EBF1FC'
typography:
  headline-xl:
    fontFamily: Inter
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 40px
    letterSpacing: -0.02em
  headline-xl-mobile:
    fontFamily: Inter
    fontSize: 26px
    fontWeight: '700'
    lineHeight: 34px
    letterSpacing: -0.02em
  headline-lg:
    fontFamily: Inter
    fontSize: 24px
    fontWeight: '700'
    lineHeight: 32px
    letterSpacing: -0.015em
  headline-md:
    fontFamily: Inter
    fontSize: 20px
    fontWeight: '600'
    lineHeight: 28px
    letterSpacing: -0.01em
  headline-sm:
    fontFamily: Inter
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
    letterSpacing: 0.01em
  label-md:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
    letterSpacing: 0.02em
  label-sm:
    fontFamily: Inter
    fontSize: 11px
    fontWeight: '600'
    lineHeight: 14px
    letterSpacing: 0.04em
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 1rem
  gutter-mobile: 0.75rem
  margin: 1.25rem
  margin-mobile: 1rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2rem
---

## Brand & Style

The design system is engineered for **FindIt - Lost & Found BSI Kaliabang**, an Android-first university utility application built on Flutter and Google Material 3 standards. It serves an academic community of students, faculty, and administrative staff who require an immediate, trustworthy, and systematic way to resolve misplaced items on campus.

### Brand Personality & Emotional Tone
The brand character is **reliable, academic, straightforward, and supportive**. Misplacing a personal belonging creates sudden distress; discovering someone else’s item brings an urge to do the right thing without bureaucratic friction. The UI conveys reassurance, administrative integrity, and campus camaraderie. It deliberately rejects noisy gamification, aggressive commercial banners, or chaotic visual noise in favor of clarity, purposeful structure, and quiet competence.

### Visual Style Movement: Material 3 Institutional Modernism
The design system operates at the intersection of **Material 3 guidelines** and **clean modern institutional utility**. It emphasizes:
- **Clarity over ornamentation:** Crisp typography, distinct status badges, and clear information hierarchy prioritize quick scanning.
- **Tonal elevation and structural cards:** Depth is achieved via soft tonal surface separation (`#F7F8FA` vs `#FFFFFF`) and minimal, soft border strokes rather than heavy drop shadows.
- **Academic authority with welcoming warmth:** Institutional primary navy/cobalt blues are paired with an energetic campus teal and unambiguous semantic signaling (verification green, warning amber, critical red).

## Colors

The color palette is anchored in university blue and clear semantic signaling. It ensures strict WCAG AA contrast compliance across mobile touch targets and ambient outdoor light conditions on campus.

### Color Roles & Hierarchy
- **Primary (`#2457C5`):** The definitive brand color. Applied to primary CTAs, active bottom navigation destinations, selected segments, and key interactive focal points.
- **Primary Dark / Tertiary (`#173B8F`):** Used for elevated headers, strong administrative actions, and focused states requiring heightened contrast.
- **Secondary (`#20A4A8`):** An optimistic campus teal utilized for secondary highlights, positive milestone indicators, reward badges, and subtle feature accents.
- **Neutral Base:** 
  - Canvas Background: `#F7F8FA` (crisp, low-strain cool gray).
  - Surface: `#FFFFFF` (pure white for cards, bottom sheets, and elevated dialogs).
  - Text Primary: `#172033` (deep slate navy ensuring sharp legibility without pure black harshness).
  - Text Secondary: `#667085` (mid-tone slate for supporting metadata, timestamps, and secondary labels).
  - Border: `#E6E9EF` (precise structural line separation).

### Semantic & Status Tokens
Status chips and tracking steppers strictly pair semantic foreground colors with their corresponding muted container backgrounds:
- **Active / Found / Verified (`#168A55` on `#E7F6EE`):** Signifies verified reports, completed claims, and successfully returned belongings.
- **Pending / In Review (`#D98A16` on `#FEF4E6`):** Highlights awaiting admin action, pending handover, or unverified claims.
- **Rejected / Urgent Lost (`#D14343` on `#FDECEC`):** Designates missing items, rejected claims, or critical campus warnings.
- **In-Transit / Matched (`#2457C5` on `#EBF1FC`):** Indicates reports currently paired or progressing through administrative handover.

## Typography

The typography uses **Inter** across all roles to ensure pristine legibility on low-to-high density mobile displays. The geometric grotesque proportions, tall x-height, and neutral counters allow fast parsing of dense campus data (e.g., student IDs, building names, timestamp logs).

### Structural Hierarchy
- **Headlines (`headline-xl` to `headline-sm`):** Reserved for screen titles, dashboard greetings, modal headings, and item card titles. Tight negative tracking creates optical cohesion on compact mobile screens.
- **Body (`body-lg` to `body-sm`):** Engineered for descriptions, incident circumstances, claim guidelines, and verification notes. Generous line heights prevent optical fatigue during multi-step reporting.
- **Labels (`label-lg` to `label-sm`):** Used strictly for CTAs, tab bars, filter pills, badge indicators, and form field metadata. Sized and weighted for touch target clarity.

## Layout & Spacing

The layout is built upon an **8pt modular spacing grid** (with a 4pt sub-grid for tight micro-elements like badge insets and icon gaps). 

### Layout Philosophy & Screen Adaptation
- **Mobile First (Android baseline: 360dp - 412dp):** 
  - Outer screen edge margin: `margin-mobile` (`16px`).
  - Column gutters: `12px` to `16px`.
  - Content lives within a single fluid column or a 2-column card grid (e.g., Explore catalog & Reward items).
- **Tablet & Foldables (600dp+):**
  - Outer canvas margins expand to `margin` (`20px` to `24px`).
  - Cards scale into multi-column responsive grids (2 to 3 columns max) while preserving maximum readable widths (capped at 680px for text forms).
- **Safe Area Insets:** Strict observance of Android gesture bars, navigation bar height (80dp for Material 3 NavigationBar), and camera punch-hole safe areas.

## Elevation & Depth

In alignment with Material 3 principles, the design system utilizes **tonal surface hierarchy combined with subtle ambient shadows** rather than harsh, deep drops.

### Elevation Hierarchy
- **Level 0 (Flat / Canvas):** `#F7F8FA`. The default screen backdrop behind feeds and forms.
- **Level 1 (Default Cards & Surfaces):** `#FFFFFF` paired with a 1px border of `#E6E9EF` and an ambient shadow: `box-shadow: 0px 2px 6px rgba(23, 32, 51, 0.04)`.
- **Level 2 (Interactive Floating / Active Cards):** Used during active drag, card hover/press, or sticky filter bars. `box-shadow: 0px 4px 12px rgba(23, 32, 51, 0.08)`.
- **Level 3 (Bottom Navigation & App Bars):** Persistent navigation components anchored to the bottom. Surface: `#FFFFFF` with a subtle top border `#E6E9EF` and `box-shadow: 0px -2px 10px rgba(23, 32, 51, 0.05)`.
- **Level 4 (Modals, Bottom Sheets & Popups):** Floating bottom sheets and verification dialogs. Surface: `#FFFFFF` with `box-shadow: 0px 8px 24px rgba(23, 32, 51, 0.14)`. Scrim overlay uses `#172033` at 40% opacity.

## Shapes

The shape system employs roundedness level **2 (Rounded)** to deliver a clean, ergonomic, and contemporary Android aesthetic.

### Shape Scale Rules
- **Standard UI Elements (`0.5rem` / `8px`):** Input fields, compact list tiles, and small image thumbnails.
- **Medium / Cards (`0.75rem` - `1rem` / `12px` - `16px`):** Primary action buttons (`12px`), standard report cards (`16px`), reward cards (`16px`), and alert notification cards.
- **Large Containers (`1.5rem` / `24px`):** Top corners of bottom sheets, banner containers, and hero profile cards.
- **Full Pill (`9999px`):** Status chips, category tag selectors, counter badges, and the primary bottom bar active pill indicators.

## Components

### 1. Buttons
- **Primary Button:** Height 48px, radius 12px, filled `#2457C5`, text `#FFFFFF` (`label-lg`). Minimum tap area conforms to 48x48dp. Disabled state: `#E6E9EF` with `#667085` text.
- **Secondary / Outlined Button:** Height 48px, radius 12px, background `#FFFFFF`, border 1.5px `#2457C5`, text `#2457C5` (`label-lg`).
- **Tonal / Surface Button:** Height 40px, radius 10px, background `#EBF1FC`, text `#2457C5` (`label-md`). Used for secondary form steps and card actions.
- **Destructive Button:** Background `#FDECEC`, text `#D14343`, border 1px `#D14343`.

### 2. Status Chips (`AppStatusChip`)
- Built with a full pill radius (`9999px`), padding 4px horizontal, 10px vertical.
- Always renders both a 6px circular indicator dot and a text label in `label-sm`. Never rely on color alone.
- Variants:
  - `Menunggu Verifikasi`: Background `#FEF4E6`, Dot & Text `#D98A16`.
  - `Aktif / Dicari`: Background `#FDECEC`, Dot & Text `#D14343`.
  - `Tersedia / Ditemukan`: Background `#E7F6EE`, Dot & Text `#168A55`.
  - `Proses Klaim`: Background `#EBF1FC`, Dot & Text `#2457C5`.
  - `Selesai`: Background `#E7F6EE`, Dot & Text `#168A55`.
  - `Ditolak`: Background `#FDECEC`, Dot & Text `#D14343`.

### 3. Cards (`ReportCard` & `RewardCard`)
- Background `#FFFFFF`, border 1px `#E6E9EF`, corner radius 16px, inner padding 16px.
- **ReportCard:** Image thumbnail (80x80px, radius 10px) paired with vertical flex column containing Item Name (`headline-sm`), Location & Timestamp with icons (`body-sm`), and anchored `AppStatusChip`.
- **RewardCard:** Image aspect ratio 16:9, point cost highlighted with secondary teal pill (`#E3F7F7`, text `#20A4A8`), and stock availability badge.

### 4. Input Fields & Selectors
- Standard text fields have height 52px, corner radius 12px, background `#FFFFFF`, border 1px `#E6E9EF`.
- Focus state: border 2px `#2457C5`, background `#FFFFFF`.
- Error state: border 1.5px `#D14343`, error label `#D14343` in `body-sm`.
- **ReportTypeSelector:** Segmented control spanning full width with 2 options ("Barang Hilang" vs "Barang Ditemukan"). Selected state fills with `#2457C5` and `#FFFFFF` text.

### 5. Checkboxes, Radio Buttons & Switches
- Standard 24x24dp touch boundaries.
- Active states use `#2457C5`. Unselected borders use `#667085`.

### 6. Stepper & Timeline (`ReportTimeline`)
- Left-aligned vertical line (`2px` width, `#E6E9EF`) connected with 20px step nodes.
- Completed steps show a solid `#168A55` circle with white check icon. Active step pulses with `#2457C5` outline ring. Future steps show `#E6E9EF` outline with white fill.

### 7. Bottom Navigation
- Material 3 container style, height 80px, background `#FFFFFF`, top border 1px `#E6E9EF`.
- 4 navigation tabs: Beranda, Jelajahi, Laporan Saya, Profil.
- Active item uses an elliptical capsule indicator (`#EBF1FC`) enclosing the primary colored icon (`#2457C5`), with label in `label-md`.