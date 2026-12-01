# Pre-Ship HIG & Accessibility Checklist

Run through this before considering a view "done". Not every item applies
to every screen — skip what's genuinely not relevant, but don't skip
silently on anything user-facing.

## Layout
- [ ] Respects safe areas; no controls under notch/home indicator/Dynamic Island.
- [ ] Works in both size classes it can appear in (at least compact iPhone
      portrait; regular iPad/landscape if the app supports it).
- [ ] No fixed-width/height frames that clip content at larger Dynamic Type
      sizes or on smaller devices.
- [ ] Supports RTL via leading/trailing (not left/right) modifiers.

## Typography
- [ ] Uses semantic text styles (`.body`, `.headline`, etc.), not fixed
      point sizes, for standard content.
- [ ] Reads correctly at largest Dynamic Type / accessibility sizes without
      truncation of critical information (previewed or tested).

## Color & contrast
- [ ] Uses semantic/system colors or Asset Catalog colors with Dark Mode
      variants — no hardcoded hex on-screen.
- [ ] Text/icon contrast meets ~4.5:1 (body) / 3:1 (large text, icons).
- [ ] State (error, success, selection) isn't conveyed by color alone.

## Components
- [ ] Uses native components (`List`, `Form`, `NavigationStack`, `.sheet`,
      `.toolbar`) rather than custom-built equivalents, unless justified.
- [ ] Exactly one clear primary action per screen; destructive actions use
      `role: .destructive` and require confirmation if irreversible.
- [ ] Tap targets are ≥44×44pt.

## States
- [ ] Empty state handled explicitly (not just a blank screen).
- [ ] Loading state handled (spinner/skeleton, not a frozen UI).
- [ ] Error state handled with plain-language message + retry, not a raw
      error code.

## Accessibility
- [ ] Icon-only controls have `.accessibilityLabel`.
- [ ] VoiceOver reading order is logical (test with grouped elements).
- [ ] Reduce Motion alternative provided for any significant animation.
- [ ] Increase Contrast / Dark Mode both look correct.

## Navigation & interaction
- [ ] Standard back button/swipe-back gesture is intact (not overridden
      without strong reason).
- [ ] Sheets/alerts have an explicit dismiss/cancel action, not just a
      gesture.
- [ ] Keyboard type / text content type set correctly for text fields.

## Motion
- [ ] Animations are purposeful, brief (~200–400ms), and use standard
      easing/transitions rather than novel custom motion.
