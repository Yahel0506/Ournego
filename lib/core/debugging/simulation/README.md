# Debug simulation

Debug-only simulator for startup, network, session, location and Google
sign-in, plus test accounts and fake businesses (`test_world/`). It feeds the app a faulty *input* and lets the production code react,
so the screens, dialogs and failure mapping you see are the real ones. See
`docs/development/plans/our-110-debug-simulation.md`.

## Layout

The panel (`presentation/pages/debug_panel_screen.dart`) is a hub: a status card
that lists what is simulated, and groups of bricks (`OurnegoBrickGroup`, the
settings-dialog layout) that open one screen per area. Each section widget in
this folder is the body of one of those screens, built from
`presentation/widgets/debug_panel_widgets.dart` (`DebugChoiceGroup`,
`DebugDescription`, `DebugSectionCaption`). A new variable needs a brick in the
hub that shows its current value as the subtitle.

## Rules

- Everything is guarded by `kDebugMode`; release builds never construct it.
- Simulate the input (HTTP error, datasource answer, SDK event), never the
  reaction.
- Anything simulated must be visible as such: the global badge, the startup
  error banner and the "Señales reales" card.
- Saved values apply to one cold start only, so the app can never get stuck.

## Adding a simulated variable

1. Add an enum and a field to `DebugSimulation` (`copyWith`, JSON, `isActive`).
2. Add the seam: a datasource decorator or an interceptor, and install it from
   `debug_overrides.dart` (providers) or `startup_fault_interceptors.dart`
   (startup).
3. Add a panel section and, if it is a scenario, a preset in
   `simulation_presets.dart`.
4. Show the real value in `real_signals_card.dart`.
5. Add tests under `test/core/debugging/simulation/`.

## Test world

`test_world/` is an in-memory backend: `TestWorld` applies the production trust
rule to five fake listings, and `TestWorld*Repository` decorators answer for
ids that start with `debug-` and delegate everything else to the real
repositories. A `TestPersona` (owner, reviewer, neighbour) makes
`currentUserIdProvider`, `authSessionStatusProvider`, `SimulatedAuthDatasource`
and the router (`debug_router_hooks.dart`) treat the app as signed in. Nothing
reaches Supabase for test ids.

Owner edits of a test listing (name, description, location, category, phone,
hours, photos) are applied to the `TestWorld`. Photos are generated PNGs (and
uploaded bytes) served by `TestImageServer` on loopback, so the production
screens keep using `Image.network`.
