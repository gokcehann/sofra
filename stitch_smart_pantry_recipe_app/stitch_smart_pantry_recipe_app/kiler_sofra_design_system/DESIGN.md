---
name: Kiler & Sofra Design System
colors:
  surface: '#fcf9f8'
  surface-dim: '#dcd9d9'
  surface-bright: '#fcf9f8'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f6f3f2'
  surface-container: '#f0eded'
  surface-container-high: '#eae7e7'
  surface-container-highest: '#e5e2e1'
  on-surface: '#1b1b1c'
  on-surface-variant: '#40493d'
  inverse-surface: '#303030'
  inverse-on-surface: '#f3f0ef'
  outline: '#707a6c'
  outline-variant: '#bfcaba'
  surface-tint: '#1b6d24'
  primary: '#0d631b'
  on-primary: '#ffffff'
  primary-container: '#2e7d32'
  on-primary-container: '#cbffc2'
  inverse-primary: '#88d982'
  secondary: '#a83900'
  on-secondary: '#ffffff'
  secondary-container: '#fc6018'
  on-secondary-container: '#531800'
  tertiary: '#ac0c18'
  on-tertiary: '#ffffff'
  tertiary-container: '#d02d2d'
  on-tertiary-container: '#ffedeb'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#a3f69c'
  primary-fixed-dim: '#88d982'
  on-primary-fixed: '#002204'
  on-primary-fixed-variant: '#005312'
  secondary-fixed: '#ffdbcf'
  secondary-fixed-dim: '#ffb59a'
  on-secondary-fixed: '#380d00'
  on-secondary-fixed-variant: '#802a00'
  tertiary-fixed: '#ffdad6'
  tertiary-fixed-dim: '#ffb3ac'
  on-tertiary-fixed: '#410003'
  on-tertiary-fixed-variant: '#930010'
  background: '#fcf9f8'
  on-background: '#1b1b1c'
  surface-variant: '#e5e2e1'
typography:
  display-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 36px
    fontWeight: '800'
    lineHeight: 44px
    letterSpacing: -0.02em
  headline-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 28px
    fontWeight: '700'
    lineHeight: 36px
    letterSpacing: -0.01em
  headline-lg-mobile:
    fontFamily: Plus Jakarta Sans
    fontSize: 24px
    fontWeight: '700'
    lineHeight: 32px
    letterSpacing: -0.01em
  headline-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 20px
    fontWeight: '600'
    lineHeight: 28px
  title-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 17px
    fontWeight: '600'
    lineHeight: 24px
  body-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 26px
  body-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 22px
  label-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 20px
    letterSpacing: 0.01em
  label-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
    letterSpacing: 0.02em
  label-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 11px
    fontWeight: '500'
    lineHeight: 14px
    letterSpacing: 0.03em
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
  space-xl: 2.25rem
---

## Brand & Style

This design system is tailored for a tactile, culinary-focused mobile utility operating in everyday, dynamic kitchen settings. The visual narrative balances Mediterranean culinary warmth with pragmatic Nordic-inspired functional minimalism. The primary audience consists of home cooks, busy meal-preppers, and nutrition-conscious individuals who frequently interact with their devices one-handed, often under varying kitchen illumination or from arm's-length countertop distances.

The design movement mixes **Culinary Modernism** with **High-Legibility Tactile Simplicity**:
- **Contrast & Legibility First**: Glare-resistant surfaces, deliberate semantic color coding, and pronounced visual hierarchies built specifically for glanceability while cooking.
- **Warm & Appetizing Atmosphere**: Moving away from sterile health-tech clinicalism by employing organic, earthy tones (sun-baked terracotta, vibrant fresh herbs, warm ceramic creams).
- **Physicality & Tactility**: Touch targets are purposefully enlarged (minimum 48px to 56px), and cards feature rounded, soft edges evocative of handcrafted ceramic tableware, reinforcing trust, comfort, and domestic calm.

## Colors

The palette directly communicates immediate culinary status without cognitive friction:

- **Primary (`#2E7D32` - Fresh Herb Green)**: Represents presence, freshness, in-stock pantry items, nutritional balance, and confirmed recipe steps. Conveys confidence and readiness to cook.
- **Secondary (`#E65100` - Warm Terracotta Tangerine)**: Applied for caloric metrics, cooking intensity, match-rate percentages ("95% Malzeme Eşleşmesi"), and high-energy interactive tags.
- **Tertiary (`#D32F2F` - Soft Clear Crimson)**: Strictly reserved for missing ingredients, essential grocery list gaps, expiration warnings, and destructive actions.
- **Canvas & Surfaces**: 
  - Canvas Ground: `#FAF9F6` (Alabaster Warm Cream), eliminating harsh glare found on harsh white displays.
  - Cards & Modals: `#FFFFFF` (Pure Porcelain) to create crisp, luminous contrast against the canvas.
- **Typography & Content Hierarchy**:
  - Primary Text: `#1E1E1E` (Dark Charcoal), providing high-contrast readability under bright kitchen hood lights.
  - Secondary Text: `#616161` (Muted Slate) for unit weights, nutritional subtitles, and pantry shelf categories.
  - Border/Dividers: `#E8E6E1` (Soft Sandstone hairline strokes).

## Typography

The typography leverages **Plus Jakarta Sans** uniformly across headlines, body copy, and UI markers. Its modern geometric backbone combined with subtle organic curves provides both contemporary aesthetic value and exceptional optical clarity on mobile viewports.

- **Cooking Step Line Heights**: Body and instructional copy utilize a deliberate line-height ratio of 1.6x (`body-lg` at 26px line height for 16px size) to prevent ocular jumping when glancing back and forth between a cutting board and the screen.
- **Numbers and Metrics**: Recipe preparation durations, caloric counts (kcal), and ingredient quantities make use of `font-feature-settings: 'tnum' on` to keep numbers tabular and cleanly aligned in vertical layouts.
- **Turkish Diacritics**: Plus Jakarta Sans natively provides balanced diacritics for Turkish characters (ç, ğ, ı, ö, ş, ü, İ), maintaining vertical metrics without clipping header ascenders.

## Layout & Spacing

The layout model is optimized strictly for mobile operating conditions (360px to 430px base viewports), expanding fluidly for tablet recipe stands (up to 768px-1024px).

- **Screen Boundaries & Safe Areas**: Standard horizontal screen margins are fixed at `1.25rem` (20px), ensuring items stay well clear of thumb bevels and curved display edges.
- **Cooking Ergonomics (Thumb Zone)**: Primary culinary actions (e.g., "Pişirmeye Başla", "Kilerime Ekle", timers) reside pinned within the bottom 25% of the viewport with a sticky bottom navigation bar or floating action pill.
- **Card Spacing**: Ingredient lists and recipe step cards use an internal padding of `space-md` (16px) with an inter-card gap of `space-sm` (8px) for list items and `space-md` (16px) for stacked actionable cards.
- **Adaptive Grid**: Single-column vertical stream on mobile devices for recipe steps and pantry management; expands to a 2-column or 3-column asymmetric layout on tablet kitchen stands.

## Elevation & Depth

This system intentionally departs from sterile digital drop shadows, instead utilizing warm, ambient depth that mirrors natural domestic light:

- **Ambient Warm Shadows**: Elevation is rendered with warm umber-tinted low-opacity drop shadows rather than cool black or synthetic grey:
  - **Level 1 (Pantry & Ingredient Cards)**: `0 2px 8px rgba(74, 52, 28, 0.04), 0 1px 2px rgba(74, 52, 28, 0.02)`.
  - **Level 2 (Active Recipe Cards, Dragging Items)**: `0 8px 24px rgba(74, 52, 28, 0.08), 0 2px 6px rgba(74, 52, 28, 0.04)`.
  - **Level 3 (Modal Sheets, Cooking Timers & Alerts)**: `0 16px 40px rgba(46, 32, 17, 0.12), 0 4px 12px rgba(46, 32, 17, 0.06)`.
- **Tonal Boundaries**: Pure white cards (`#FFFFFF`) are framed by an ultra-thin 1px border (`#E8E6E1`) to guarantee clear card separation against the `#FAF9F6` background even on screens with reduced brightness or viewing angles.

## Shapes

The shape vocabulary is friendly, organic, and contemporary, using a structural baseline radius of **16px** (equivalent to `roundedness: 2` / `rounded-2xl` scale) to evoke the soft contouring of organic ingredients and ceramic tableware.

- **Cards & Sheets**: Set to `1rem` (16px) on small elements and `1.5rem` (24px) for bottom sheets, modal containers, and hero recipe photography cards.
- **Pills & Tags**: Chips for ingredient availability, allergen badges, and calorie pills utilize full capsule radii (`9999px`) to emphasize tap accessibility and distinct separation from informational cards.
- **Buttons**: Core CTA buttons use `0.875rem` (14px) or full pill styles depending on action prominence.

## Components

### 1. Buttons
- **Primary Action (Cooking & Confirmed Additions)**: Solid `#2E7D32` background with `#FFFFFF` text. Minimum height 52px. Micro-feedback on press includes a subtle scale down (`0.98`) to confirm wet or quick finger taps.
- **Secondary Highlight (Match & Calorie Exploration)**: Solid `#E65100` background or filled container with `#FFFFFF` text.
- **Ghost / Outline Buttons**: Transparent background, 1.5px stroke using `#E8E6E1`, dark charcoal text `#1E1E1E`.

### 2. Ingredient Availability Chips (Pantry Match Tags)
- **Available ("Dolapta Var")**: Light sage container (`#E8F5E9`), deep green label (`#2E7D32`), accompanied by an enclosed checkmark icon.
- **Missing ("Eksik Malzeme")**: Light crimson container (`#FFEBEE`), clear red label (`#D32F2F`), accompanied by an inline "+" button to directly append to the grocery list.
- **High Match Badge**: `#E65100` pill badge with bold white label denoting match percentage (e.g., `"%92 Uyumlu"`).

### 3. Recipe Cards & Pantry List Cards
- **Base Card**: White `#FFFFFF` card, 16px corner radius, hairline `#E8E6E1` border, warm ambient shadow Level 1.
- **Ingredient Item Row**: 56px minimum height row with checkbox or status pill on the right, ingredient name in `title-sm`, and remaining shelf-life or portion count in `body-md` muted slate.

### 4. Calorie & Nutritional Counters
- Compact pill-shaped modules featuring numeric emphasis. Numerical values formatted in `headline-md` tabular figures with accompanying metric labels (`kcal`, `protein`, `karb`) in `label-sm` uppercase.

### 5. Checkboxes, Toggles & Kitchen Interaction
- Checkboxes feature an oversized 24x24px tap surface with a 32x32px hit-target buffer. When marked as added or completed, an animated `#2E7D32` fill triggers.
- Step-by-step cooking progress checkboxes strikethrough completed step instructions and lower step card opacity to 60%, maintaining visual clarity on the active task.

### 6. Kitchen Mode Step-by-Step Viewer (Specialized Component)
- Immersive high-contrast full-width layout: font sizes scale up 20% (`headline-lg-mobile` or `body-lg` at 18px), buttons become full-width 56px fixed blocks, and automatic device screen sleep is inhibited.