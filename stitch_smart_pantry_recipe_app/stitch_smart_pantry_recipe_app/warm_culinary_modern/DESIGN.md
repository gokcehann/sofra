---
name: Warm Culinary Modern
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
  on-surface-variant: '#554241'
  inverse-surface: '#303030'
  inverse-on-surface: '#f3f0ef'
  outline: '#887271'
  outline-variant: '#dbc1bf'
  surface-tint: '#9a4342'
  primary: '#5c1517'
  on-primary: '#ffffff'
  primary-container: '#7a2b2b'
  on-primary-container: '#ff9692'
  inverse-primary: '#ffb3af'
  secondary: '#7d5700'
  on-secondary: '#ffffff'
  secondary-container: '#febe47'
  on-secondary-container: '#704e00'
  tertiary: '#302f2e'
  on-tertiary: '#ffffff'
  tertiary-container: '#474544'
  on-tertiary-container: '#b6b2b1'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#ffdad8'
  primary-fixed-dim: '#ffb3af'
  on-primary-fixed: '#400106'
  on-primary-fixed-variant: '#7b2c2c'
  secondary-fixed: '#ffdeaa'
  secondary-fixed-dim: '#fabc44'
  on-secondary-fixed: '#271900'
  on-secondary-fixed-variant: '#5f4100'
  tertiary-fixed: '#e6e1df'
  tertiary-fixed-dim: '#cac6c4'
  on-tertiary-fixed: '#1d1b1a'
  on-tertiary-fixed-variant: '#484645'
  background: '#fcf9f8'
  on-background: '#1b1b1c'
  surface-variant: '#e5e2e1'
typography:
  headline-xl:
    fontFamily: Plus Jakarta Sans
    fontSize: 36px
    fontWeight: '800'
    lineHeight: 44px
    letterSpacing: -0.03em
  headline-xl-mobile:
    fontFamily: Plus Jakarta Sans
    fontSize: 30px
    fontWeight: '800'
    lineHeight: 36px
    letterSpacing: -0.025em
  headline-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 26px
    fontWeight: '800'
    lineHeight: 32px
    letterSpacing: -0.02em
  headline-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 20px
    fontWeight: '700'
    lineHeight: 26px
    letterSpacing: -0.015em
  headline-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 17px
    fontWeight: '700'
    lineHeight: 22px
  body-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 16px
    fontWeight: '500'
    lineHeight: 24px
  body-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
  body-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 13px
    fontWeight: '400'
    lineHeight: 18px
  label-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 15px
    fontWeight: '700'
    lineHeight: 20px
  label-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 13px
    fontWeight: '600'
    lineHeight: 16px
  label-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 11px
    fontWeight: '600'
    lineHeight: 14px
    letterSpacing: 0.02em
rounded:
  sm: 0.5rem
  DEFAULT: 1rem
  md: 1.5rem
  lg: 2rem
  xl: 3rem
  full: 9999px
spacing:
  gutter: 1rem
  gutter-sm: 0.75rem
  margin: 1.25rem
  margin-mobile: 1rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2rem
---

## Brand & Style

This design system embodies a fresh, welcoming, and vibrant culinary lifestyle aesthetic. It captures the comforting warmth of home cooking paired with the crispness of modern, mobile-first product design. 

The aesthetic is characterized by:
- **Warmth and Approachability:** Soft dusty peach and blush canvas tones replace clinical pure whites for screen backgrounds, making prolonged browsing relaxing and tactile.
- **Vibrant Energy:** Rich burgundy / crimson red primary CTAs paired with warm golden amber accents guide attention, communicate appetizing vitality, and spark joyful interaction.
- **Friendly Modernism:** Distinctive rounded geometry (16–24px card radii alongside full pill buttons), generously spaced elements, and expressive geometric sans-serif typography create an inviting, human-centric tone.

## Colors

The palette balances warm organic tones with crisp functional accents:

- **Primary (`#7A2B2B`):** Deep rich burgundy/crimson. Used for decisive call-to-actions, onboarding primary buttons, full-width action bars ("Get Started", "Contact our special chef"), and primary confirmation states.
- **Secondary (`#F4B63F`):** Golden honey / mustard amber. Used for navigational badges, category highlights, discovery indicators ("See All"), active bottom navigation tabs, and secondary interactive actions ("How to make").
- **Tertiary (`#EDE8E6`):** Soft grayish-sand. Serves as low-contrast, non-distracting backgrounds for search inputs, pill filters, inactive segmented controls, and secondary container fills.
- **Neutral (`#1E1E1E`):** Deep soft charcoal. Used for primary typography, icons, and prominent headers, delivering rich contrast against light containers without the harshness of pure black (`#000000`).
- **Canvas Base:** Soft warm dusty peach-pink (`#FBF0EC`) forms the ambient page background, contrasting softly with clean pure white (`#FFFFFF`) elevated cards.

## Typography

The typography relies entirely on **Plus Jakarta Sans**, utilizing its geometric proportions, open apertures, and contemporary feel. 

- **Headlines:** Set in Extra Bold (`800`) and Bold (`700`) weights with tight letter spacing for impactful titles and hero catchphrases ("It's Cooking Time!").
- **Body:** Set in Medium (`500`) and Regular (`400`) weights with generous line-heights to ensure effortless readability for culinary recipes, lists, and instructions.
- **Labels & Microcopy:** Crisp Semibold (`600`) and Bold (`700`) styling ensures readability inside compact pill buttons, timing badges, and category tabs.

## Layout & Spacing

The layout is structured around an adaptive 4-column mobile grid expanding to 8 and 12 columns on tablet and desktop screens:

- **Mobile Viewport:** Outer canvas margins are fixed at `1.25rem` (20px) to provide safe framing against screen edges while maximizing horizontal real estate. Internal horizontal gutters measure `0.75rem` to `1rem` between card tiles.
- **Vertical Rhythm:** A strict 8pt base grid governs element spacing. Component interiors rely on `space-sm` (8px) and `space-md` (16px) for item gaps, and `space-lg` (24px) to separate distinct semantic sections (e.g., separating "Categories" from "Popular Dishes").
- **Scroll Alignment:** Horizontal carousels and lists bleed edge-to-edge with matching internal padding to preserve natural finger gestures and alignment.

## Elevation & Depth

Visual hierarchy uses a combination of tonal contrast and warm ambient drop shadows:

- **Ambient Drop Shadows:** Rather than cool gray shadows, elevation is achieved with warm, diffused drop shadows (`0 8px 24px rgba(180, 130, 110, 0.08)` to `0 12px 32px rgba(180, 130, 110, 0.12)`). This keeps white cards floating naturally above the soft blush canvas.
- **Floating Containers:** White elevated surfaces (`#FFFFFF`) group interactive content (cards, recipe detail containers, floating navigation bars) with subtle ambient lift and no harsh outlines.
- **Recessed Surfaces:** Interactive fields such as search bars and inactive segmented chips employ a recessed or flush presentation via flat fill (`#EDE8E6`) without borders or drop shadows.

## Shapes

The design system embraces an ultra-friendly, pill-dominant shape profile:

- **Action Buttons & Chips:** Always fully pill-shaped (`border-radius: 9999px`) for CTA buttons, recipe badge tags, search bars, and floating status indicators.
- **Cards & Primary Modules:** Employ soft corners ranging from `16px` to `24px` (`rounded-lg` to `rounded-xl`), creating inviting frames for food photography and ingredient lists.
- **Bottom Navigation Dock:** Uses a pill-rounded floating white bar with rounded inner active state pills.

## Components

### Buttons
- **Primary Action Button:** Full-width or inline pill shape, solid `#7A2B2B` background, white text (`#FFFFFF`), `font-weight: 700`, height 56px on mobile, with a soft matching glow shadow (`0 8px 20px rgba(122, 43, 43, 0.3)`).
- **Secondary / Mini Action Button:** Honey-gold background (`#F4B63F`), dark charcoal text (`#1E1E1E`), height 32–36px, fully rounded pill radius. Used for "See All" and "How to make" micro-actions.

### Search Inputs
- **Search Bar:** Pill-shaped (`border-radius: 9999px`), light muted cream-gray background (`#EDE8E6`), no border. Features a subtle search icon (`#7A7573`) paired with placeholder text in `14px` Regular.

### Content & Recipe Cards
- **Food Display Card:** Crisp white container (`#FFFFFF`), 16–20px corner radius, warm ambient drop shadow. Contains top-cropped food photography, bold dish title (`headline-sm`), category metadata in muted charcoal (`#7A7573`), and bottom-anchored action pill paired with a bookmark icon.
- **Category Thumbnail Card:** White rounded square tile (`#FFFFFF`) with subtle shadow, containing centered circular/rounded meal imagery above a concise category title.

### Chips & Segmented Controls
- **Filter Chips:** Pill shape with 32px height. Active state takes `#F4B63F` fill with `#1E1E1E` text; inactive state uses pure white or `#EDE8E6` with neutral text.

### Floating Bottom Navigation
- **Dock Bar:** Elevated floating rounded dock (`24px` border radius) in `#FFFFFF` with warm elevation. Features icon items with active tabs highlighted by a pill-shaped golden amber container (`#F4B63F`) displaying the icon alongside bold section text.