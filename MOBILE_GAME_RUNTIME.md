# Mobile game runtime decision

## Decision

Use Flutter as the installable Android/iOS shell and load the existing deployed
web app in the platform WebView. The website keeps ownership of navigation,
authentication, Three.js rendering, the shared TypeScript simulation, REST and
Socket.IO sessions. The default web URL is `https://footbal.deeplearn.vn/` and
can be overridden at build time with `--dart-define=DC_WEB_URL=...`.

## Findings from the attached source project

- The attached source simulation is `shared/engine/FootballEngine.ts` (2,245 lines),
  with adjacent formation and AI modules. Its public boundary is suitable for a
  port: configure clubs/formations, submit `PlayerControlInput`, call `step`,
  and read a `MatchSnapshot`.
- The React renderer is separate in `src/game/ThreeFootballCanvas.tsx`. It
  builds its scene from TypeScript/Three.js modules for the stadium, player
  rigs, ball and crowd. Flutter already has a native `three_js` scene; the
  source builders cannot be imported directly into Dart.
- The server's `POST /api/matches/solo` creates a solo match record. The
  realtime `MatchSessionManager.startOnlineSession` is invoked for room
  matches, not by the solo route. Therefore the current solo endpoint cannot
  be treated as a hosted solo game loop.
- This source revision adds authenticated skill-loadout endpoints at
  `GET/PUT /api/skills/loadout`, a 42-skill catalog in `shared/skills.ts`, and
  save/restore support for solo checkpoints. The Flutter client loads and saves
  position-based skill selections using the same loadout DTO. Solo setup fetches
  both selected clubs' starting rosters, and the Dart engine now uses each slot's
  attributes and deterministically resolves default skills from the source
  position pool, player ID, and affinity stats. Player pace/dribbling affect
  movement, shooting affects shot error and speed, passing affects pass error,
  and tackling uses the source defending/dribbling comparison and skill bonuses.
  AI difficulty decision intervals, shot ranges, and pass/shot error settings
  also follow the source strategy table. Stamina is now stored per formation
  slot for both clubs, retained when a player becomes the active carrier or
  restart taker, and updated for off-ball runs, AI pressing and AI possession
  runs using source drain/recovery rates and skill modifiers. Defensive AI
  assigns the nearest away outfielder to press within the source difficulty's
  press radius, keeps the remaining players on formation support movement, and
  uses source tackle timing and the defending-versus-dribbling success formula.
  Defensive teammate AI also assigns the nearest eligible support player to
  press, keeps other outfielders on their formation/run targets, and transfers
  control when a support defender wins possession. Loose-ball recovery checks
  every eligible player. Keeper tracking predicts the crossing lane and triggers
  a lateral dive with source timing/reach; the 3D scene animates the actual
  keeper slot after active-player swaps. Goals and fouls add bounded stoppage
  time, which is announced and applied at each half end.
  AI carriers now steer toward goal, evade their nearest defender laterally,
  and sprint based on source-style pressure and stamina conditions. Mobile
  controls now expose a THRU action: it uses source leading-pass targeting and
  through-ball loft when the home player has possession, and starts a slide
  tackle with source slide reach and slide-skill foul reduction when defending.
  Reckless slide fouls now use source card probabilities; a second yellow sends
  the player off and removes that slot from movement, passes and ball pickup.
  Goalkeeper positioning now includes source sweeper/command-box behavior, and
  catches/parries apply source reaction, reach, height, and Steel Hands values.
- The source deployment config names `https://footbal.deeplearn.vn` as its
  frontend and `https://apifootbal.deeplearn.vn` as its API/socket origin. The
  Flutter app loads the frontend origin directly; site-owned authentication,
  controls and match routes stay within that web client.

## Runtime boundaries

| Mode | Simulation owner | Rendering owner | Persistence |
| --- | --- | --- | --- |
| Solo vs AI | Shared TypeScript engine in the website | Website Three.js scene in WKWebView/Android WebView | Existing REST solo create/complete endpoints |
| Online 1v1 | Existing backend worker and Socket.IO | Website Three.js scene in WKWebView/Android WebView | Existing backend match records |

The Flutter app now opens the same web homepage as a browser, allowing players
to use the website's match setup and touch gamepad. WebView JavaScript, browser
history/back handling, loading progress and a retry state are enabled. Android
requires internet permission and API 24 or later. The web deployment must remain
reachable for the app to start; the native Dart match screen is not the active
runtime in this configuration.

## Existing native prototype

The formation and early movement slices are implemented in
`lib/game/formation.dart` and `lib/game/solo_match_engine.dart`: all three source
formation layouts and dynamic anchor calculations are ported; solo setup picks
a shape for each side; support players move to tactical anchors; the AI carrier
advances, evades nearby pressure and may shoot in range; controlled-player
movement has acceleration, momentum, sprint stamina drain and recovery; and
the ball now uses pitch-scaled meter-per-second velocity, gravity, air drag,
turf friction, ground bounce, spin curve, goal-height checks and loose-ball
pickup. A nearby teammate who gathers a pass becomes the controlled player.
Holding PRESS attempts a timed tackle with a miss cooldown; the AI can also win
possession with a close-range tackle. The current phase slice also models two
halves, halftime, fulltime, kickoff delays, goal celebrations, throw-ins,
corners, goal kicks, missed-tackle fouls, free kicks and box penalties. Restart
takers move to the ball, defenders move back from free kicks, and penalty
players are placed outside the box with the keeper on the line. Match time
pauses during stoppages. Goalkeepers track incoming shot lanes,
make proximity saves or parries, catch slower balls, and automatically
distribute to a teammate after a short hold. Saves are recorded locally. The
mobile skill editor ports the attached source's 42-entry catalog and persists
per-position choices; the solo striker uses the power-shot, counter-burst and
poacher effects. Solo match events include goals, halftime/fulltime, stoppage
time, fouls, penalties, cards and goalkeeper saves.
Movement speeds are expressed from the source engine's meter-per-second values
in normalized pitch coordinates. This remains a partial simulation port, not
full source parity. Positions, velocities, stamina, cards and send-offs are
tracked by formation slot, but per-player action timers/fall states, the full
source tactical model, exact ball targeting and some rare restart transitions
remain simplified. The human side exposes one controlled player at a time;
eligible support players can press, recover the ball and take control after
winning it. The AI actively controls its nearest defender and current carrier,
while its other players follow formation and attack-run targets. Shot
attribution/assists, offside and some statistics still need a source-aligned
pass. The engine should not be described as a complete port until those
behaviors are implemented and compared against the TypeScript engine with
repeatable match inputs.

## Build status

The Android debug APK builds at `build/app/outputs/flutter-apk/app-debug.apk`.
The unsigned iOS debug app builds at `build/ios/iphoneos/Runner.app`; it still
needs signing before device distribution.
