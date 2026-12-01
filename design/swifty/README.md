# swifty

An agent skill that turns any Copilot-compatible agent into an Apple
Human Interface Guidelines (HIG)-aware SwiftUI/UIKit designer.

It's triggered whenever you ask an agent to design, build, or review the UI
of a Swift view for iOS, iPadOS, macOS, watchOS, tvOS, or visionOS, and
grounds every layout/typography/color/component/navigation decision in
Apple's HIG (https://developer.apple.com/design/human-interface-guidelines),
translating it into idiomatic SwiftUI code.

## What's included

- `SKILL.md` — entry point: when to use the skill, workflow, and
  non-negotiable core rules.
- `references/foundations.md` — layout & spacing, typography, color,
  materials, SF Symbols, motion.
- `references/components.md` — navigation, buttons, lists/forms, sheets/
  alerts/menus, controls.
- `references/patterns.md` — common screens: onboarding, settings, empty/
  loading/error states, search, forms.
- `references/swiftui-conventions.md` — idiomatic SwiftUI code patterns
  (toolbars, adaptive layout, accessibility hooks, previews).
- `references/checklist.md` — pre-ship HIG/accessibility checklist.

## Install

Using the [Skills CLI](https://skills.sh/):

```bash
npx skills add DuncanScu/swifty
```

Or install globally so it's available in every project:

```bash
npx skills add DuncanScu/swifty -g
```

## Usage

Once installed, just ask your agent to design or review a SwiftUI view,
e.g.:

> Design a SwiftUI settings screen with account, notifications, and a
> destructive "Delete Account" action.

The agent will apply this skill automatically based on its description.

## License

MIT
