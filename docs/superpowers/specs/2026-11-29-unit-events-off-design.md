# Turned-off unit frames stop their events (short design)

Approved by the player on 2026-11-29 (backlog: "Turned-off unit frames could unregister their events").

## Intent

At the moment, a unit frame that is turned off only hides. That covers a module turned off in the AnotherHUD box, and a party or boss slot that is not shown (for example the player with "Show Player" off). Such a frame still gets every health, power, cast, name and roster event of its unit and runs its update on each one. Turned off, it should cost nothing.

## Goals

- **Off:** a frame turned off (`Base.applyFrame` with the module off or its slot off) unregisters all its events at once, so its update never runs.
- **On again:** turned on, it registers the same events again (from the options it was created with), and its combat flag is read fresh (it drives the fading). Then it updates as usual.
- **Group blocks:** the Party and Boss holders (`Units/Group.lua`) drop their roster / encounter events while the module is off and get them back when it is on.

## Non-goals

- No visible change and no new setting.
- The resource and XP / Reputation bars are not part of this.
- The aura containers belong to the client and are not touched.

## Constraints

- Registering and unregistering events is not a protected action, so it runs at once, in combat too, not through `ns.Combat.after`.

## Approaches

- **Chosen:** unregister on turn-off and register again on turn-on.
- **Dropped:** an "enabled?" check in every handler. It still wakes the frame on every event, so it saves almost nothing.
- **Dropped:** rebuilding frames on toggle. That means secure frame work, which can't run in combat.

## Left to the builder

- How the event options are kept on the frame.
- The test fakes needed for `UnregisterAllEvents`. The fake keeps `_events`.
