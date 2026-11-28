---
name: design-responsivo
description: Estratégias mobile-first, breakpoints, layouts fluidos e abordagem adaptativa para todos os dispositivos.
---

# Responsive Design

> Design for the smallest screen first, then enhance for larger ones.

## Scope
Use this skill when implementing or auditing responsive layouts, defining breakpoints, handling mobile navigation, designing touch interfaces, or optimizing for different viewport sizes.

## Principles
1. Mobile-First: Design for 375px and scale up
2. Content-First Responsiveness: Structure follows content needs, not device assumptions
3. Fluid over Fixed: Use relative units (rem, %, vw/vh) over px
4. Touch-First Interactions: Every interactive element must work on touch
5. Performance Is Responsive: Mobile users deserve fast experiences too

## Rules

### Breakpoints
- DO: Minimum breakpoints: 375px (mobile), 768px (tablet), 1024px (laptop), 1440px (desktop)
- DO: Base breakpoints on content needs, not specific devices
- DO: Use `min-width` queries (mobile-first) over `max-width`
- DON''T: Create more than 5-6 breakpoints

### Typography
- DO: Base font size 16px minimum on mobile
- DO: Use `clamp()` for fluid typography: `clamp(1rem, 2.5vw, 1.5rem)`
- DO: Line length: 45-75 characters per line across breakpoints
- DON''T: Use fixed px for font sizes (use rem)

### Layout
- DO: Single column layout on mobile for most content
- DO: CSS Grid for two-dimensional layouts
- DO: Flexbox for one-dimensional layouts (rows or columns)
- DO: `max-width` containers to prevent ultra-wide layouts: max 1440px
- DON''T: Horizontal scrolling (except intentional carousels)

### Navigation
- DO: Hamburger menu for mobile (with visible label "Menu")
- DO: Bottom navigation for apps with 3-5 primary sections
- DO: Touch targets min. 44x44px
- DON''T: Hide critical navigation behind too many taps

### Images & Media
- DO: Use `srcset` and `sizes` for responsive images
- DO: `aspect-ratio` to prevent layout shifts
- DO: WebP format with JPEG/PNG fallback

## Checklist
- [ ] Mobile-first CSS (min-width queries)
- [ ] 4 core breakpoints defined
- [ ] No horizontal scrolling on any breakpoint
- [ ] Touch targets min. 44x44px
- [ ] `clamp()` for fluid typography
- [ ] Images use srcset with WebP
- [ ] No fixed-width containers below 1440px
