# Common Screen Patterns

Practical, HIG-aligned patterns for frequently-requested screens. Use these
as a starting structure, then adapt to the specific app.

## Onboarding

- Keep it short — 1–3 screens max; every screen must earn its place.
- Ask for permissions (notifications, location, camera) **in context**,
  right before the feature that needs them — not all up front in onboarding.
- Provide a visible way to skip non-essential steps.

## Settings

- Use `Form` with grouped `Section`s; group by theme (Account, Notifications,
  Privacy, About) with short section footers instead of long paragraphs.
- Put destructive/irreversible actions (Sign Out, Delete Account) in their
  own section near the bottom, styled with `.foregroundStyle(.red)` /
  `role: .destructive`, and confirm via alert or confirmation dialog.

## Empty states

- Every list/collection that can be empty needs an explicit empty state:
  a short headline, one supporting sentence, and (if actionable) a single
  clear call-to-action button — not just a blank screen.
- Use `ContentUnavailableView` (iOS 17+) for standard empty/error/search-no-
  results states instead of a bespoke `VStack`.

## Search

- Attach `.searchable(text:)` to the container it filters; show scoped
  suggestions or recent searches when the field is focused and empty.
- Debounce/update results as the user types; show a lightweight loading
  indicator only if a network round-trip is involved.
- Pair with `ContentUnavailableView.search` for no-results state.

## Forms / data entry

- Use `Form` + `Section` with clearly labeled fields; group related fields
  (e.g. address lines) in one section.
- Inline, immediate validation feedback (e.g. red helper text under a field)
  rather than only validating on submit.
- Keep the primary submit action reachable (toolbar "Done"/"Save" or a
  bottom button) and disable it (not hide it) until the form is valid.
- Use the correct `keyboardType`/`textContentType` (e.g. `.emailAddress`,
  `.telephoneNumber`, `.oneTimeCode`) so the system keyboard and autofill
  behave correctly.

## Loading & error states

- Use `ProgressView()` for indeterminate loading; avoid blocking the whole
  screen with a spinner when only part of the content is loading — prefer
  skeleton/placeholder content or per-section spinners.
- On error, show what went wrong in plain language plus a retry action;
  avoid raw error codes/technical text in user-facing copy.
- Distinguish between "no content yet" (empty state) and "failed to load"
  (error state) — they need different messaging and actions.

## Confirmation & destructive flows

- Any irreversible, high-impact action (delete account, permanently remove
  data) needs a confirmation step (`.alert` or `.confirmationDialog`) that
  restates what will happen, with a `role: .destructive` confirm button and
  an easy Cancel.
- Don't require confirmation for low-stakes, easily-undoable actions (e.g.
  toggling a setting) — that adds friction without benefit.
