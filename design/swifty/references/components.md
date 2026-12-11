# Components

Source of truth: https://developer.apple.com/design/human-interface-guidelines
sections on Navigation and search, Buttons, Lists and tables, Sheets,
Alerts, Menus, Toggles/pickers/steppers.

## Navigation

- **Tab bars** (`TabView`): use for 3–5 top-level, peer sections of an app
  that a user jumps between. Each tab needs a clear SF Symbol + short label.
  Don't use a tab bar for a linear/drill-down flow.
- **NavigationStack / push navigation**: use for drilling into hierarchical
  detail (list → item → sub-detail). Always show a clear back affordance
  (the default back button/gesture — don't hide or replace it without
  strong reason).
- **Sidebar / NavigationSplitView**: prefer on iPad and Mac (and large
  iPhones in landscape) over a tab bar when there are many sections or the
  app benefits from a persistent list + detail layout.
- **Search**: use `.searchable()` attached to the list/content it filters;
  put it where users expect — top of a list, not buried in a menu.
- Keep navigation **shallow** — HIG favors flat hierarchies; if you're
  nesting more than ~3 levels deep, reconsider the information architecture.

## Buttons & actions

- Use `Button` with a clear verb label ("Save", "Delete Account") — avoid
  vague labels like "OK" for anything with real consequence.
- One **primary action** per screen/section, styled prominently
  (`.buttonStyle(.borderedProminent)`); secondary actions use `.bordered`
  or plain/text style; destructive actions use `.destructive` role
  (`Button("Delete", role: .destructive)`) which HIG expects to render red.
- Don't put more than ~2–3 buttons of equal visual weight together; establish
  clear hierarchy.
- Toolbar actions (`.toolbar { ToolbarItem }`) for screen-level actions
  (edit, add, share); in-content buttons for actions on specific items.

## Lists, tables & forms

- Use `List` for any scrollable, selectable, or swipe-actionable collection
  of items — don't hand-roll with `ScrollView`/`VStack` unless you need a
  layout `List` can't express (e.g. a custom grid — then use `LazyVGrid`).
- Use `Form` for settings/data-entry screens — it gives the standard grouped
  inset appearance and correct control styling for free.
- Support swipe actions (`.swipeActions`) for common per-row operations
  (delete, favorite, archive) instead of always requiring edit mode.
- Use section headers/footers to group related rows and give short
  explanatory footers instead of long inline help text.

## Sheets, alerts, menus & popovers

- **Sheets** (`.sheet`): use for a focused, self-contained task the user
  can dismiss (compose, filters, a single settings page). Provide an
  explicit Cancel/Done or Close action — don't rely solely on the drag-down
  gesture for confirmable actions.
- **Full-screen covers**: reserve for immersive or onboarding-style flows,
  not routine tasks.
- **Alerts** (`.alert`): reserve for critical, blocking information or
  destructive confirmations. Keep the title short, message one sentence,
  and no more than two buttons where possible (plus Cancel).
- **Confirmation dialogs** (`.confirmationDialog`): use for destructive
  actions triggered from a specific control (e.g. action sheet from a
  toolbar button), especially on iPhone.
- **Menus** (`Menu`, context menus via `.contextMenu`): use for secondary
  actions that don't need to be always visible; group with `Divider()` and
  mark destructive items with `role: .destructive`.
- **Popovers**: prefer on iPad/Mac for transient, anchored content; on
  iPhone they auto-adapt to a sheet — don't fight that adaptation.

## Controls

- `Toggle` for binary on/off settings (not a custom switch view).
- `Picker` (segmented, wheel, or menu style depending on option count) for
  choosing among a small-to-medium set of options; use `.pickerStyle()` to
  match context (segmented for 2–4 inline choices, menu/navigation-link
  style for longer lists in a `Form`).
- `Stepper` for small numeric increments, `Slider` for continuous ranges.
- Use `.disabled()` (with reduced opacity, which SwiftUI applies
  automatically) rather than hiding controls that are temporarily
  unavailable, so layout stays stable and intent stays clear.
