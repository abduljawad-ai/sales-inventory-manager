---
name: "Shopify Polaris Ledger"
description: "A high-contrast, daylight-first retail ledger and inventory design system for ShopStock on Windows and Android, modeled on Shopify Polaris."
---

## Overview

Shopify Polaris Ledger is built for busy mobile phone and spare-parts shop counters. It pairs a calm, neutral light-gray workspace with Shopify Green (`#00654B` / `#008060`) for primary navigation and key actions, charcoal ink (`#181C1F`) for effortless readability, and warm amber/crimson accents for urgent alerts like low stock, unpaid udhaar, and below-price sales. The aesthetic is **Crisp Counter Utility**: flat tonal layers, 1px hairline borders, generous 48px+ tap targets, and large tabular numbers so an owner can scan today's sales, profit, and live counter activity in under two seconds.

## Colors

The palette anchors on **Shopify Green** (`#00654B` / `#008060`) for primary navigation and key actions, **Neutral Charcoal** (`#5F5E5E`) for secondary emphasis, and semantic **Success** (`#006C50`) and **Warning** (`#895100`) roles strictly for status badges, profit indicators, and low-stock or discount flags.

- **Light mode default:** High-contrast charcoal ink (`#181C1F`) on crisp white cards (`#FFFFFF`) over a calm neutral light-gray canvas (`#F6FAFE` / `#F1F4F8`).
- **Dark mode support:** Deep charcoal-slate surfaces (`#101417` canvas, `#0A0F12` elevated cards, `#181C1F` sidebar, `#3E4944` hairline borders) with vibrant mint-emerald primary (`#75D9B3`), emerald success (`#67DBB1`), amber warning (`#FFB86D`), and crisp off-white text (`#DFE3E7`), never pure black.

```yaml
colors:
  light:
    primary: "#00654B"
    on-primary: "#FFFFFF"
    primary-container: "#008060"
    on-primary-container: "#D6FFEB"
    secondary: "#5F5E5E"
    on-secondary: "#FFFFFF"
    secondary-container: "#E4E2E1"
    on-secondary-container: "#656464"
    tertiary: "#8F3F37"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#AE564D"
    on-tertiary-container: "#FFF2F1"
    error: "#BA1C00"
    on-error: "#FFFFFF"
    error-container: "#FFDAD3"
    on-error-container: "#8E1300"
    background: "#F6FAFE"
    on-background: "#181C1F"
    surface: "#F6FAFE"
    surface-dim: "#D7DADF"
    surface-bright: "#F6FAFE"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F1F4F8"
    surface-container: "#EBEEF3"
    surface-container-high: "#E5E8ED"
    surface-container-highest: "#DFE3E7"
    on-surface: "#181C1F"
    surface-variant: "#D9E5DD"
    on-surface-variant: "#3E4944"
    outline: "#6E7A73"
    outline-variant: "#BDC9C2"
    inverse-surface: "#2D3134"
    inverse-on-surface: "#EEF1F5"
    inverse-primary: "#75D9B3"
    warning: "#895100"
    on-warning: "#FFFFFF"
    warning-container: "#FFDCBD"
    on-warning-container: "#2C1600"
    success: "#006C50"
    on-success: "#FFFFFF"
    success-container: "#84F8CC"
    on-success-container: "#002116"
  dark:
    primary: "#75D9B3"
    on-primary: "#003828"
    primary-container: "#008060"
    on-primary-container: "#D6FFEB"
    secondary: "#C8C6C6"
    on-secondary: "#303030"
    secondary-container: "#474747"
    on-secondary-container: "#B6B5B4"
    tertiary: "#FFB4AB"
    on-tertiary: "#5C1814"
    tertiary-container: "#AE564D"
    on-tertiary-container: "#FFF2F1"
    error: "#FFB4A5"
    on-error: "#650B00"
    error-container: "#8E1300"
    on-error-container: "#FFDAD3"
    background: "#101417"
    on-background: "#DFE3E7"
    surface: "#101417"
    surface-dim: "#101417"
    surface-bright: "#353A3D"
    surface-container-lowest: "#0A0F12"
    surface-container-low: "#181C1F"
    surface-container: "#1C2023"
    surface-container-high: "#262A2E"
    surface-container-highest: "#313539"
    on-surface: "#DFE3E7"
    surface-variant: "#3E4944"
    on-surface-variant: "#BDC9C2"
    outline: "#87948D"
    outline-variant: "#3E4944"
    inverse-surface: "#DFE3E7"
    inverse-on-surface: "#2D3134"
    inverse-primary: "#006C50"
    warning: "#FFB86D"
    on-warning: "#492900"
    warning-container: "#683C00"
    on-warning-container: "#FFDCBD"
    success: "#67DBB1"
    on-success: "#003828"
    success-container: "#00513C"
    on-success-container: "#84F8CC"
```

## Typography

**Schibsted Grotesk** brings crisp, authoritative geometry to page titles and summary metric figures. **Commissioner** serves as the high-legibility body and label font at a minimum `16px` body size for effortless reading at a shop counter. **Spline Sans Mono** renders tabular numeric figures, timestamps, and `Rs` currency values where alignment matters.

```yaml
typography:
  display-lg:
    fontFamily: "Schibsted Grotesk"
    fontSize: 36px
    fontWeight: 700
    lineHeight: 44px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Schibsted Grotesk"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.25px
  headline-lg:
    fontFamily: "Schibsted Grotesk"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 36px
    letterSpacing: -0.25px
  headline-md:
    fontFamily: "Schibsted Grotesk"
    fontSize: 22px
    fontWeight: 600
    lineHeight: 28px
    letterSpacing: -0.15px
  title-lg:
    fontFamily: "Schibsted Grotesk"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: 0px
  title-md:
    fontFamily: "Commissioner"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Commissioner"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0px
  body-md:
    fontFamily: "Commissioner"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 22px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Commissioner"
    fontSize: 15px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0.1px
  label-md:
    fontFamily: "Commissioner"
    fontSize: 13px
    fontWeight: 600
    lineHeight: 18px
    letterSpacing: 0.2px
  label-sm:
    fontFamily: "Commissioner"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0.2px
  mono-lg:
    fontFamily: "Spline Sans Mono"
    fontSize: 22px
    fontWeight: 600
    lineHeight: 28px
    letterSpacing: -0.2px
  mono-md:
    fontFamily: "Spline Sans Mono"
    fontSize: 15px
    fontWeight: 500
    lineHeight: 20px
    letterSpacing: 0px
```

## Layout & Spacing

Windows desktop layouts use a persistent `220px` left navigation rail paired with a fluid main workspace (`24px` page padding, `16px` grid gaps, `20px` card padding). On Android mobile, the rail collapses to a bottom navigation bar and multi-column grids stack into a single column. All interactive targets maintain at least `48px` height. Spacing follows a strict `4px` base unit.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 20px
  page-margin: 24px
  section: 32px
```

## Elevation & Depth

Hierarchy relies on **tonal surface steps and crisp 1px hairline borders** (`outline-variant`) rather than heavy drop shadows. The app shell sits on `surface-container-low`, while primary data cards and the live activity feed sit on `surface-container-lowest` (`#FFFFFF` in light mode) with a `1px` border. Interactive cards and buttons shift subtly in background tone on hover.

## Shapes

**Crisp Counter** geometry keeps containers structured and approachable: `12px` radius on summary tiles and feed panels, `8px` radius on buttons, inputs, and navigation items, and `9999px` pill radius reserved exclusively for compact status chips (such as `Sold below price`, `Low stock`, and live status indicators).

```yaml
rounded:
  sm: 4px
  DEFAULT: 8px
  md: 12px
  lg: 16px
  full: 9999px
```

## Motion & Micro-interaction

Motion is brisk and functional. Hover and press states respond in `100ms` so counter actions feel immediate. New live-feed sales entries slide and fade in over `220ms` using an ease-out curve. Nothing loops or pulses purely for decoration; `prefers-reduced-motion` is respected.

```yaml
motion:
  state-change:
    duration: 100ms
    delay: 0ms
    timingFunction: ease-out
  feed-enter:
    duration: 220ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 150ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

Copy uses **simple, everyday English** with zero technical jargon:

- **Terminology (Wording Guide):** Always say **Home** (not Dashboard), **Stock** (not Inventory), **Selling price** (not Sale price / list price), **Buying price** (not Cost price), **Udhaar (pay later)** (not Credit), **Sold below price** (not Discount variance), **Cancel sale** (not Void sale), and **Owes / Balance** (not Outstanding receivable).
- **Capitalisation:** Sentence case for headings, labels, and button text (`Today's sales`, `Low-stock items`, `Sold below price`).
- **Currency & Time:** Format Pakistani Rupees as `Rs 3,500` with thousands separators and no decimals unless non-zero. Show times in local shop time (`3:42 PM`, `Asia/Karachi`).
- **Error & Empty States:** Plain sentences naming what happened and what to do next (e.g., *"No sales yet today. New sales will appear here live."*).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **List** → `@components/list.html` — `list-single`, `list-two-line`, `list-leading-icon`, `list-trailing-action`, `list-interactive`, `list-interactive-2`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
