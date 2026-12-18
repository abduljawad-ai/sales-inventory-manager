---
name: "Deep Teal Ledger"
description: "A high-contrast, daylight-first retail ledger and inventory design system for ShopStock on Windows and Android."
---

## Overview

Deep Teal Ledger is built for busy mobile phone and spare-parts shop counters. It pairs a calm, daylight-first pale mint-gray workspace with a confident deep teal primary and warm rust accents for urgent alerts like low stock, unpaid udhaar, and below-price sales. The aesthetic is **Crisp Counter Utility**: flat tonal layers, 1px hairline borders, generous 48px+ tap targets, and large tabular numbers so an owner can scan today's sales, profit, and live counter activity in under two seconds.

## Colors

The palette anchors on **Deep Teal** (`#005154` / `#0F6B6E`) for primary navigation and key actions, **Rust Terracotta** (`#AC3400`) for secondary emphasis and attention states, and semantic **Success** (`#006D30`) and **Warning** (`#9B4500`) roles strictly for status badges, profit indicators, and low-stock or discount flags.

- **Light mode default:** High-contrast dark ink (`#181C1C`) on crisp white cards (`#FFFFFF`) over a pale mint-gray canvas (`#F7FAF9`).
- **Dark mode support:** Deep charcoal-teal surfaces (`#101414` / `#181C1C`) with light teal primary (`#87D3D6`) and soft off-white text (`#E0E3E3`), never pure black.

```yaml
colors:
  light:
    primary: "#005154"
    on-primary: "#FFFFFF"
    primary-container: "#0F6B6E"
    on-primary-container: "#9CE9EC"
    secondary: "#AC3400"
    on-secondary: "#FFFFFF"
    secondary-container: "#FD6B36"
    on-secondary-container: "#5D1900"
    tertiary: "#6F3B18"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#8C522D"
    on-tertiary-container: "#FFD3BB"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FFDAD6"
    on-error-container: "#93000A"
    background: "#F7FAF9"
    on-background: "#181C1C"
    surface: "#F7FAF9"
    surface-dim: "#D8DBDA"
    surface-bright: "#F7FAF9"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F1F4F4"
    surface-container: "#ECEEEE"
    surface-container-high: "#E6E9E8"
    surface-container-highest: "#E0E3E3"
    on-surface: "#181C1C"
    surface-variant: "#DAE5E4"
    on-surface-variant: "#3F4949"
    outline: "#6F7979"
    outline-variant: "#BEC9C8"
    inverse-surface: "#2D3131"
    inverse-on-surface: "#EEF1F1"
    inverse-primary: "#87D3D6"
    warning: "#9B4500"
    on-warning: "#FFFFFF"
    warning-container: "#FFDBCA"
    on-warning-container: "#331200"
    success: "#006D30"
    on-success: "#FFFFFF"
    success-container: "#95F8A7"
    on-success-container: "#00210A"
  dark:
    primary: "#87D3D6"
    on-primary: "#003738"
    primary-container: "#0F6B6E"
    on-primary-container: "#9CE9EC"
    secondary: "#FFB59D"
    on-secondary: "#5D1800"
    secondary-container: "#B43700"
    on-secondary-container: "#FFD8CC"
    tertiary: "#FFB68C"
    on-tertiary: "#512302"
    tertiary-container: "#8C522D"
    on-tertiary-container: "#FFD3BB"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
    background: "#101414"
    on-background: "#E0E3E3"
    surface: "#101414"
    surface-dim: "#101414"
    surface-bright: "#363A3A"
    surface-container-lowest: "#0B0F0F"
    surface-container-low: "#181C1C"
    surface-container: "#1C2020"
    surface-container-high: "#272B2B"
    surface-container-highest: "#323535"
    on-surface: "#E0E3E3"
    surface-variant: "#3F4949"
    on-surface-variant: "#BEC9C8"
    outline: "#889393"
    outline-variant: "#3F4949"
    inverse-surface: "#E0E3E3"
    inverse-on-surface: "#2D3131"
    inverse-primary: "#0A696C"
    warning: "#FFB68E"
    on-warning: "#532200"
    warning-container: "#763300"
    on-warning-container: "#FFDBCA"
    success: "#79DB8D"
    on-success: "#003916"
    success-container: "#005323"
    on-success-container: "#95F8A7"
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
