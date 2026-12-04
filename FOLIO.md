# Folio design system for websites

Folio uses warm paper in light mode and near-black charcoal in dark mode. Square edges, thin rules, and monospace labels echo the desktop. A small orange mark shows where to look or act.

## Colors

| Use | Light | Dark |
| --- | --- | --- |
| Page background | `#f5f2ea` | `#0d0d0c` |
| Main text | `#292824` | `#dedbd2` |
| Secondary text | `#59564f` | `#aaa79f` |
| Panel and input background | `#e8e3d8` | `#242423` |
| Divider and panel border | `#8b8578` | `#383835` |
| Hover background | `#ddd7ca` | `#30302e` |
| Selection background | `#ddd7ca` | `#383835` |
| Orange accent | `#a63717` | `#ff6338` |
| Text on orange | `#fffaf2` | `#0d0d0c` |

Use main text on selected backgrounds. Follow the visitor’s system color preference when both palettes are available. Keep orange for keyboard focus, carets, current items, and errors. Pair error color with a message that tells the visitor what to fix.

## Type and layout

- Use Departure Mono for headings, navigation, and short labels. Use Iosevka for code. Fall back to the system monospace font. Use a system sans-serif for longer prose.
- Set body text at 16 px with about 1.6 line spacing. Start with 32 px for page titles, 24 px for section headings, and 14 px for labels.
- Use a single main column with 16 px side gutters on small screens and 32 px on wider screens. Keep paragraphs to about 65 characters per line.
- Use 8 px between closely related items, 16 px inside panels, and 32 px between sections. Keep text and controls left aligned.
- Use square corners, flat fills, and 1 px rules. Keep state changes immediate.

## Common components

- **Navigation and lists.** Mark the current item with the selection background and a 2 px orange edge. Identify the current page in the markup too.
- **Links.** Underline links in prose and keep them in the main text color.
- **Buttons.** Fill the primary button with the main text color and set its label in the page background color. Give secondary buttons a thin border and the hover background on hover.
- **Inputs.** Use the panel background, a visible label above the field, and an orange caret. Use the secondary text color for input borders that need to stand out from the page.
- **Keyboard focus.** Give controls a 2 px orange outline with a 2 px gap. Reserve the subtler divider color for decorative rules and panel edges.

The palette comes from [the Folio desktop configuration](home/laptop.nix#L605). The type sizes, prose font, and spacing are defaults for websites.
