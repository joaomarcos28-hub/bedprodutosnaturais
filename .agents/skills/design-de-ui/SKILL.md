---
name: design-de-ui
description: Layouts, componentes, hierarquia visual, sistemas de grid e design systems para interfaces web profissionais.
---

# UI Design

> Professional web interfaces through systematic layouts, clear visual hierarchy, and consistent components.

## Scope
Use this skill when: Creating layouts, designing UI components, establishing visual hierarchy, defining grid systems, building styleguides or design tokens, or auditing existing interfaces for visual consistency.

## Principles
1. User-Centered Design Over Aesthetics
2. Visual Hierarchy Determines Perception: Size, color, contrast, position control what users see first
3. Consistency Builds Trust: Identical elements must look and behave identically everywhere
4. Reduction Is Strength: Every element without purpose must be removed
5. The Grid Is the Foundation

## Rules

### Layout & Grid
- DO: Use a 12-column grid for desktop
- DO: Use an 8px baseline grid for all spacing (8, 16, 24, 32, 48, 64px)
- DO: Set a maximum content width of 1200-1440px
- DON'T: Place more than 3-4 content blocks side by side on desktop

### Visual Hierarchy
- DO: Establish at least 3 hierarchy levels: primary, secondary, tertiary
- DO: Make the most important element at least 1.5x larger than the second
- DON'T: Use more than 3 different font sizes in a single viewport area
- DON'T: Place multiple equally weighted CTAs in same viewport

### Components
- DO: Use established UI patterns for standard interactions
- DO: Define clear states for inputs: default, hover, focus, active, disabled, error
- DO: Include progress indicators for multi-step processes

### Whitespace & Spacing
- DO: Use generous whitespace between sections (min. 64-96px vertical on desktop)
- DO: Place related elements close, separate groups far (Gestalt proximity)

### Styleguide & Design Tokens
- DO: Create a styleguide BEFORE implementation
- DO: Use design tokens: `--color-primary`, `--spacing-lg`, `--font-heading`
- DON'T: Use magic numbers (hardcoded pixel values)

## Patterns
- Hero Section: Large visual + headline (max. 7 words) + subline + CTA
- Card Layout (Bento Grid): Modular cards, max. 6-9 on desktop
- Sticky Navigation: Header remains visible, max. height 64px
- Modals: Centered overlay, dimmed background, focus trap, Escape closes

## Checklist
- [ ] 12-column grid with 8px baseline defined
- [ ] Maximum content width set (1200-1440px)
- [ ] Only ONE primary CTA per viewport
- [ ] All components have defined states
- [ ] Whitespace between sections consistent (min. 64px)
- [ ] Design tokens in place and applied
- [ ] No dark patterns
- [ ] Modals have focus trap and escape-to-close
