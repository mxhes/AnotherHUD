# Detached bars hide in vehicles like the Player frame (short design)

The player approved this on 2026-11-29. Backlog item: "Detached resource bar (and detached cast bar) hide in vehicles like the Player frame".

## Intent

The Player frame hides in a vehicle when its "Show in vehicle" option is off (pet battles always hide it). This is a state driver built with `UnitState.visibility("player", showInVehicle)`.

The attached resource bar and cast bar hang under the Player frame, so they hide with it. Detached, they sit on their own holders on `UIParent` and stay on screen. They should hide and show exactly when the Player frame does.

## Goals

- The detached cast bar holder (`Units/PlayerCastBar.lua`) and the detached resource bar holder (`Bars/Resource.lua`) get the Player frame's visibility condition as a state driver. This happens only while the bar is detached and on, and Edit Mode is closed.
- **Edit Mode open:** the driver comes off and the holder is simply shown, so it can be selected and moved. When Edit Mode closes, the driver comes back.
- **Not detached, or off:** there is no driver and the holder is hidden, as now.
- Changing the Player's "Show in vehicle" applies to the holders at once. The Player's apply already re-applies both modules.

## Non-goals

- No new setting. The bars follow the Player's.
- No fading with the Player frame.

## Approaches

- **Chosen:** give the holders the Player's state driver. The client runs it, in combat too.
- **Dropped:** parenting the holders to the Player frame. They would inherit its fading and scale.
- **Dropped:** showing and hiding them on vehicle events. That is not allowed in combat for frames anchored to secure ones, and it duplicates the condition.

## Left to the builder

- One shared helper in `Units/Base.lua` that both holders use.
