# Foundations

Source of truth: https://developer.apple.com/design/human-interface-guidelines/layout,
`/typography`, `/color`, `/materials`, `/sf-symbols`, `/motion`, `/icons`.

## Layout & spacing

- Design in points, not pixels. Base spacing unit is **8pt**; use multiples
  (4, 8, 12, 16, 20, 24, 32) for margins/padding. Default screen margins on
  iPhone are **16pt** (20pt on larger devices is also common).
- Use `List`/`Form` for scrolling content with standard insets instead of
  manually laying out `ScrollView` + `VStack` with custom padding, unless you
  need a fully custom layout.
- Group related controls with visual proximity and whitespace rather than
  borders/dividers where possible.
- Design for **adaptive layout**: support all size classes (compact/regular)
  via `@Environment(\.horizontalSizeClass)`, `NavigationSplitView` for
  iPad/Mac, and `ViewThatFits` for flexible content instead of fixed frames.
- Respect **safe areas**; only ignore them intentionally (e.g. background
  images) via `.ignoresSafeArea()`, never for interactive controls.
- Support **right-to-left** languages: use leading/trailing modifiers
  (`.padding(.leading)`, `HStack` order) not `.left`/`.right`.

## Typography

- Use **Dynamic Type** text styles, not fixed sizes: `.largeTitle`, `.title`,
  `.title2`, `.title3`, `.headline`, `.body`, `.callout`, `.subheadline`,
  `.footnote`, `.caption`, `.caption2`.
- Support text scaling up to at least the larger accessibility sizes; test
  with `.dynamicTypeSize(...DynamicTypeSize.accessibility3)` or the
  Accessibility Inspector.
- For custom point sizes (rare — e.g. a stylized numeral), use
  `@ScaledMetric` so it still scales with Dynamic Type.
- System font (San Francisco) is the default; only use a custom font for
  strong brand reasons, and still make it respect Dynamic Type via
  `.font(.custom(_:size:relativeTo:))`.
- Limit line length to a comfortable reading measure; avoid ultra-wide text
  blocks on iPad/Mac — constrain with `.frame(maxWidth:)`.

## Color

- Use **semantic/system colors** (`Color.primary`, `.secondary`, `.accentColor`,
  `Color(uiColor: .systemBackground)`, `.systemGroupedBackground`) so the UI
  adapts automatically to Light Mode, Dark Mode, and Increase Contrast.
- Define custom brand colors in the **Asset Catalog** with both Light and
  Dark (and optionally High Contrast) variants — never hardcode a single hex
  value for something shown on screen.
- Maintain **4.5:1 contrast** for body text, 3:1 for large text/icons
  (WCAG AA, referenced by HIG accessibility guidance).
- Never use color as the *only* signal for state (error/success/selection);
  pair with icon, text, or shape change too.
- The accent color should be used sparingly and consistently for
  interactive/tappable elements, not for decoration.

## Materials & depth

- Use system materials (`.ultraThinMaterial`, `.thinMaterial`, `.regularMaterial`,
  `.thickMaterial`) for translucent surfaces like toolbars/overlays instead
  of flat semi-transparent colors — matches system chrome and adapts to
  content behind it and Dark Mode/Reduce Transparency settings.
- Keep elevation subtle: rely on system-provided shadows/materials for
  sheets, cards, and menus rather than heavy custom shadows.

## Icons & SF Symbols

- Prefer **SF Symbols** (`Image(systemName:)`) over custom icon assets —
  they auto-align with text baselines, scale with Dynamic Type via
  `.imageScale()`/`font()`, and support variable color/weight rendering
  (`.symbolRenderingMode(.hierarchical)`, `.palette`, `.multicolor`).
- Match icon weight to adjacent text weight using `.fontWeight()` on the
  symbol or `.font(.body.weight(.semibold))`.
- Use consistent symbol variants (e.g. always `.fill` in a filled context
  like a selected tab) across the app.
- Only create a custom icon when no SF Symbol fits; follow the SF Symbols
  app's grid/stroke conventions if you must draw one for a custom asset.

## Motion

- Use standard system animations/transitions (`.animation(.default, value:)`,
  `.easeInOut`, `matchedGeometryEffect`, standard `.sheet`/push transitions)
  rather than inventing novel motion.
- Keep motion purposeful and brief (typically 200–400ms); avoid animating
  purely for decoration.
- Respect **Reduce Motion**: check
  `@Environment(\.accessibilityReduceMotion)` and provide a cross-fade or
  instant alternative instead of large/parallax motion when it's enabled.
