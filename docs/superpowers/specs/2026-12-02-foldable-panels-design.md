# Foldable Edit Mode panels: design

Approved in chat 2026-12-02 (short design; no mockup: Blizzard's own Edit
Mode expander look, no new art).

## Intent

The Edit Mode settings panels have grown too tall (the Player panel stacks
about 30 rows in eight sections). The player wants them smaller without
moving settings out of Edit Mode.

## Design

- Every section title in a module's Edit Mode panel becomes LibEditMode's
  `Expander` row (the arrow Blizzard uses). Clicking it opens / closes that
  section; the rows of a closed section are hidden (`hidden` function on
  each row), and the dialog re-lays itself out (`RefreshWidgets` -> `Layout`).
- Each section folds on its own (no accordion: closing the others would
  need LibEditMode internals, and the library stays unmodified).
- First time: every section closed except the module's first one (Size on
  the unit frames).
- The open / closed state is saved per module and section, account-wide
  (`AnotherHUDDB.panelOpen[moduleId][section] = true | false`), not per
  profile or Edit Mode layout.
- Library Reset Settings (`set(..., fromReset = true)`) leaves the fold
  state alone.
- Fallbacks unchanged in kind: no Expander type -> Divider rows (nothing
  folds), no Divider -> the disabled checkbox line.

## Approaches

1. **Foldable sections (picked by the player).**
2. Hide rows that don't apply (e.g. cast bar sizes with Show cast bar off):
   saves little, Player panel stays tall. Not now.
3. Move rare settings to the options page: shorter, but settings leave the
   frame they belong to. Not picked.

## Not changed

The AnotherHUD box (frame on / off list), the options page, Reset
Settings, our Settings button, the settings lists themselves.
