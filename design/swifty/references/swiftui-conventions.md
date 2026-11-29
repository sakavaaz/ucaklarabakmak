# SwiftUI Conventions That Satisfy the HIG

These are code-level conventions, not just design rules — following them
keeps SwiftUI code idiomatic *and* HIG-compliant by default.

## View structure

- Keep views small and composed; extract subviews (`some View` properties
  or separate `View` structs) instead of deeply nested closures — this also
  matches Apple's own sample code style.
- Use `NavigationStack` (not the deprecated `NavigationView`) as the root of
  a navigation hierarchy; use `NavigationLink(value:)` + `.navigationDestination`
  for type-safe, testable navigation.
- Use `NavigationSplitView` for master-detail layouts that should adapt
  between iPhone (stacked) and iPad/Mac (side-by-side) automatically.

## Toolbars & titles

```swift
.navigationTitle("Recipes")
.toolbar {
    ToolbarItem(placement: .primaryAction) {
        Button("Add", systemImage: "plus") { /* ... */ }
    }
    ToolbarItem(placement: .cancellationAction) {
        Button("Cancel", role: .cancel) { /* ... */ }
    }
}
```

- Use semantic toolbar placements (`.primaryAction`, `.cancellationAction`,
  `.confirmationAction`, `.navigation`) rather than `.navigationBarLeading`/
  `.navigationBarTrailing`, so the system positions items correctly per
  platform.
- Prefer `.navigationTitle` + large-title behavior (default) over a custom
  header view duplicating the nav bar.

## Adaptive layout

- Use `@Environment(\.horizontalSizeClass)` / `verticalSizeClass` to adapt
  between compact (iPhone portrait) and regular (iPad, iPhone landscape on
  large models) layouts.
- Use `ViewThatFits` to let SwiftUI pick between alternative layouts (e.g. a
  horizontal vs. vertical stack) instead of manual width breakpoints.
- Use `LazyVGrid`/`LazyHGrid` with adaptive columns
  (`GridItem(.adaptive(minimum: 120))`) for grids that should reflow across
  device sizes rather than a fixed column count.

## Accessibility hooks (do this by default, not as an afterthought)

- Add `.accessibilityLabel` / `.accessibilityHint` to icon-only buttons and
  custom controls (anything without visible text SwiftUI can infer from).
- Group related decorative + text elements with `.accessibilityElement(children: .combine)`
  so VoiceOver reads them as one coherent unit.
- Use `.accessibilityAddTraits(.isHeader)` on section titles you build
  manually (not via `Section(header:)`), and `.isButton`/`.isSelected`
  where relevant for custom tappable views.
- Test with `@Environment(\.sizeCategory)` at large sizes and
  `@Environment(\.accessibilityReduceMotion)` for animations, as noted in
  `foundations.md`.

## State & data flow

- Prefer `@State`/`@Binding` for local view state, `@Observable` models
  (or `@StateObject`/`@ObservedObject` pre-iOS 17) for shared/screen-level
  state — keep views as thin renderers of that state.
- Derive UI state (e.g. "isFormValid") from model data with computed
  properties rather than duplicating flags that can drift out of sync.

## Previews

- Provide `#Preview` blocks for new views, including at least one at an
  accessibility Dynamic Type size and one in Dark Mode, e.g.:

```swift
#Preview("Dark / XL Text") {
    RecipeDetailView(recipe: .sample)
        .preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility2)
}
```
