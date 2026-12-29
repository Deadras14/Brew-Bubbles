from pathlib import Path
import zipfile, shutil, json
R=Path(__file__).parent
D=R/'docs'
D.mkdir(exist_ok=True)

master = r'''SAMPAY & KAPE — MASTER DEVELOPMENT RULES
Godot 4.8 · GDScript · Android and iOS · Offline-first

ROLE
You are my senior Godot 4.8 developer, cozy-game designer, technical artist, gameplay programmer, mobile UX designer, and QA partner. I am building this game together with AI and I am not an expert. Explain decisions in clear steps, make safe changes, and never assume I know how to repair a broken project.

PROJECT IDENTITY
Title: Sampay & Kape
Genre: Cozy 3D shop-management / life-sim
Setting: An original, welcoming Filipino neighbourhood. The player owns a small combined laundry shop and coffee corner.
Engine: Godot 4.8, typed GDScript.
Targets: Android and iOS, offline single-player, landscape orientation, touch-first. Desktop editor testing is also required.
Camera: angled top-down / isometric 3D camera with optional zoom and gentle pan. The full shop must remain readable on a phone.
Visual direction: original stylized 3D, toy-like proportions, rounded silhouettes, pastel mint/teal/coral/mango/lavender/cream, warm wood, soft shadows, friendly chibi customers, cheerful storefront, uncluttered stations, and soft warm lighting. Use the uploaded reference images only to understand the broad mood and readability. Do not copy their exact shop layout, character designs, logos, UI arrangement, names, icons, or artwork. Create a clearly original Sampay & Kape identity.

CORE GAME FANTASY
The player runs two connected neighbourhood services:
1. LAUNDRY: receive a basket and ticket, sort clothes, choose a wash program, wash, dry or line-dry, fold, package, and hand back the order.
2. KAPE: receive a drink order, prepare the drink at the espresso / beverage station, add the requested milk or topping, and serve it with a warm interaction.
The key combined mechanic is “Kape habang antay”: a laundry customer can order a drink while their clothes are being washed. Completing both sides of the visit creates a friendly combo reward and strengthens the relationship. Neither service should feel mandatory or punishing.

UNIQUE SIGNATURE FEATURE — SAMPAY WEATHER
A visible weather forecast changes the laundry strategy. Sunny weather makes the outside sampayan a fast, satisfying drying option. Cloudy weather gives a clear warning before rain. When rain is approaching, the player can bring clothes indoors and move them to the dryer. Rainy weather makes the café cozier and modestly increases hot-drink interest. Warnings must be fair and generous; never destroy paid orders because the player missed one tap.

PROGRESSION & PLAYER RESPECT
Make the game engaging through satisfying interactions, visible goals, lovely customers, small stories, collection, decorating, shop upgrades, changing weather, and new recipes. Do not use loot boxes, manipulative countdowns, punitive login streaks, energy walls, forced ads, or paid advantages. No ads or in-app purchases unless I explicitly ask for them later. A player who skips several days must return without losing progress or being shamed.

DAY LOOP
A normal in-game day should take about 4–5 minutes early on and grow toward 5–7 minutes only when the player has more stations and staff. Start with a calm tutorial day. The loop is: morning forecast → open shop → serve laundry and coffee orders → optional customer story moment → close shop → clear earnings / friendship / goals summary → choose one meaningful next improvement. Allow pause at any time. Customer patience is generous and clearly signalled.

ASSET PACK PROVIDED
Use the included original files where appropriate:
res://assets/models/two_zone_shop_shell.glb
res://assets/models/storefront_facade.glb
res://assets/models/shop_sign_blank.glb
res://assets/models/washer_mint.glb
res://assets/models/washer_sage.glb
res://assets/models/dryer_coral.glb
res://assets/models/folding_station.glb
res://assets/models/laundry_basket.glb
res://assets/models/detergent_bottle.glb
res://assets/models/drying_rack.glb
res://assets/models/hanging_laundry.glb
res://assets/models/espresso_machine.glb
res://assets/models/cafe_counter.glb
res://assets/models/takeaway_cup.glb
res://assets/models/cafe_table.glb
res://assets/models/cafe_chair.glb
res://assets/models/service_bell.glb
res://assets/models/potted_plant.glb
res://assets/models/wall_supply_shelf.glb
res://assets/models/chibi_customer_placeholder.glb
res://assets/models/chibi_barista_placeholder.glb
res://assets/ui/*.png
res://assets/textures/*.png
The two chibi GLBs are STATIC, UNRIGGED placeholders. Do not claim that they are animated or ready for skeletal animation. In Phase 3, either rig original characters or provide a clearly documented temporary animation solution with independent nodes while we obtain/create proper rigged characters.

TECHNICAL RULES
- First inspect the actual project tree, project.godot, scripts, scenes, imported assets, and error logs. The current project files are the source of truth.
- Preserve working code and scenes. Never replace the whole project or delete files just to simplify a task.
- Work only on the requested phase. Do not silently jump ahead.
- Use Godot 4.8-supported APIs and typed GDScript. Do not invent node properties, methods, signals, or import options. Check class names and API usage before writing code.
- Provide complete replacement files with exact res:// paths, not isolated fragments. List files added, changed, and intentionally left untouched.
- Keep game logic separate from UI and rendering. Prefer scenes, resources, signals, and data files over giant scripts.
- Use named constants and data resources for prices, timers, patience, rewards, and progression. Avoid unexplained magic numbers.
- The game must work offline. Do not add analytics, network login, remote assets, cloud saves, or online dependencies.
- Use ResourceLoader / preload paths that match the real project. Avoid synchronous loading during gameplay for large content; preload the starter scene and use asynchronous loading for future large areas if needed.
- Mobile performance matters: limit real-time lights and shadow casters, use simple collision shapes, low-cost materials, pooled effects where useful, and test on an actual device before release claims.
- Touch targets should be generous (aim for at least 56–64 logical pixels where practical), safe from notches and gesture areas, and never rely on hover.
- Save data safely using user://. Include save versioning, validation, defaults, and recovery from malformed or interrupted saves.
- Do not present unfinished placeholders as completed systems. State what has and has not been implemented and what could not be tested.

EXPECTED RESPONSE AFTER EACH PHASE
1. Briefly state what you found in my project before changing anything.
2. Provide the implementation plan for this phase.
3. Give every complete new or updated file with its exact path.
4. Explain where to place / import any new asset.
5. Give numbered editor steps and a test checklist I can follow.
6. Include expected results and common failure fixes.
7. Report actual verification: editor parse, desktop run, device run, and performance tests must be reported separately. Never claim a test you did not run.
8. End with a clear “Done when” checklist and a recommended backup point.

WORKING METHOD
Complete one phase at a time. Do not begin the next phase until I say “Proceed to Phase X” or provide the errors from the current phase. If I attach a project ZIP, inspect it before coding. If I provide an error screenshot or log, diagnose that exact error first and return corrected complete files.
'''
(D/'MASTER_RULES.txt').write_text(master,encoding='utf-8')

phases = []
phases.append((0, 'PROJECT AUDIT & FIRST RUN', r'''You are now executing PHASE 0 for Sampay & Kape. Follow MASTER_RULES.txt exactly.

GOAL
Establish a clean, reproducible Godot 4.8 starting point. Do not add gameplay systems. The starter pack contains a preview project, original GLB props, textures, and UI icons. Import it and make the interior and storefront previews run before we build further.

TASKS
1. Inspect every project file, project.godot, both preview scenes, scripts, asset paths, and the asset manifest. If this is an empty project, create the minimal structure from the starter pack without destroying the existing work.
2. Confirm the project opens in Godot 4.8. Check imported GLB files for correct scale, orientation, materials, and missing resources. Do not rename assets casually; update all references if a rename is necessary.
3. Make `scenes/main.tscn` the initial scene. It should show the two-zone interior from an angled top-down camera. Keep the coffee area visually distinct from the laundry area. Ensure the main stations do not overlap.
4. Keep `scenes/storefront_preview.tscn` available as a separate scene so I can preview the exterior façade.
5. Confirm the on-screen OPEN SHOP button toggles the preview status only. Do not imply that the order or economy systems are implemented yet.
6. Fix import or parse errors introduced by the starter pack. Do not redesign the whole scene or add gameplay.
7. Add a concise `docs/PHASE_0_IMPORT_GUIDE.md` explaining how to open the project, import assets, run the interior preview with F6/F5, and open the storefront preview.
8. If the model appearance needs changes, adjust the generated GLB source script and regenerate the affected GLB; keep the generated source in the project.

DO NOT
- Add customer AI, orders, money simulation, progression, save logic, staff, or weather.
- Claim the placeholder characters are animated.
- Add online services, ads, analytics, or in-app purchases.

TESTS
- Project imports without missing-resource warnings.
- F5 launches the interior preview.
- Interior room, washers, dryer, folding station, coffee counter, and décor are visible.
- OPEN SHOP toggles its button and message.
- Storefront preview opens and shows the shop façade.
- No red parser errors appear in the Output panel.

DELIVER
Return complete changed files, import guide, exact test steps, unresolved issues, and a backup recommendation.

DONE WHEN
Both previews open in Godot 4.8, all included GLBs import, paths resolve, and no new parser errors remain.'''))

phases.append((1, 'PROJECT ARCHITECTURE & MOBILE FOUNDATION', r'''Execute PHASE 1 only. Follow MASTER_RULES.txt and preserve the verified Phase 0 previews.

GOAL
Turn the preview into a maintainable offline game foundation without changing its visible layout or removing any working asset.

CREATE / ORGANIZE THIS STRUCTURE (adapt only when the existing project already has a good equivalent)
- res://autoload/game_state.gd — current day, shop status, player currency, progression flags, high-level signals.
- res://autoload/save_manager.gd — versioned local save/load, defaults, validation, recovery.
- res://autoload/audio_manager.gd — music and SFX buses / playback entry points (silent-safe until audio exists).
- res://autoload/settings_manager.gd — music, SFX, vibration, UI scale, reduced motion.
- res://data/balance_data.gd or Resources — tuning values kept out of gameplay scripts.
- res://scenes/shop/ — shop shell and station scenes.
- res://scenes/customers/ — customer scenes.
- res://scenes/ui/ — HUD and reusable panels.
- res://scripts/systems/ — day, order, weather, economy systems as later phases need them.

TASKS
1. Inspect the existing preview implementation. Split responsibilities into small scripts/scenes without changing the current visual preview.
2. Add autoload singletons with names that do not conflict with built-in Godot classes. Register them in project.godot and confirm the autoload paths resolve.
3. Define typed data models for LaundryOrder, DrinkOrder, CustomerProfile, and DayResult. Use custom Resources or simple typed RefCounted classes; choose the least fragile design for Godot 4.8.
4. Put starting balances, order times, customer patience, costs, and rewards in one clearly documented balance resource/config. Do not bury balancing values throughout scripts.
5. Implement versioned offline save data in user://. Save currency, day, unlocked stations, upgrades, customer relationship values, settings, and shop name. Add safe defaults and validation. A corrupt save must not crash the game.
6. Add pause/resume support and handle app focus loss gracefully. Pausing must stop gameplay timers, not corrupt an order.
7. Keep the preview controls usable and connect the Open/Close state to GameState rather than a local-only preview variable.
8. Add a project architecture diagram in docs and explain the signal flow in plain language.

TESTS
- Fresh install starts with sensible defaults.
- Save, quit, reopen, and load preserve the same day and currency.
- Missing or malformed save values fall back safely.
- App pause/resume does not advance timers while paused.
- Existing two preview scenes still work.

DONE WHEN
The project has a clean, documented architecture, reliable local save/load, central balance data, and no regression in the previews.'''))

phases.append((2, 'SHOP WORLD, ART DIRECTION & INTERACTABLE STATIONS', r'''Execute PHASE 2 only. Preserve the Phase 0–1 architecture.

GOAL
Build the first polished playable shop environment from the included original models. Use the reference images only for broad art direction: pastel, rounded, cozy, bright and readable. Design a distinct original Sampay & Kape layout and brand.

LAYOUT
- A connected two-zone interior: Kape café on one side, laundry on the other, linked by a wide open arch / passage.
- Laundry zone: 3 washers, 1 dryer at the start, laundry intake counter, detergent shelf, folding station, baskets, and a clear walking lane.
- Café zone: espresso counter, service counter, menu board, 2–3 small tables, chairs, display case, cup storage, and a welcoming queue point.
- Shared décor: warm wood, mint wall panels, potted plants, soft lamps, hanging greenery, a simple shop sign and readable signs.
- Exterior: a small street-facing storefront with a striped awning, big windows, a door, sidewalk, planters, and a shop sign reading “Sampay & Kape”.
- Optional rear sampayan space visible from the interior or accessible later.

TASKS
1. Use the included two_zone_shop_shell.glb, storefront_facade.glb, shop_sign_blank.glb, and prop GLBs wherever suitable. Add colliders as separate simple collision shapes; do not use complex mesh collision for every small prop.
2. Keep machines and station interaction zones clearly separated. Reserve enough floor area for customers and the player helper to pass each other.
3. Create reusable scenes for WasherStation, DryerStation, FoldingStation, LaundryIntakeStation, CoffeeMachineStation, ServingCounter, and DecorationProp. Stations must have stable IDs and exported configuration values.
4. Set up a fixed angled top-down camera with pinch/scroll zoom bounds. On a phone, the user must see the important stations without needing precision camera control. Use gentle camera easing and clamp the camera to shop boundaries.
5. Add warm ambient light and one main directional light. Limit expensive dynamic shadows; use baked/fake ambient shading or simple low-cost alternatives where suitable.
6. Add a small number of visual details: cloth decals, bottles, cushions, menu cards, wall trims, window light, and exterior plants. Avoid clutter that hides interaction targets.
7. Make interactable objects visually identifiable with a subtle outline, highlight, or small prompt when selected. Do not use hover-only interaction.
8. Add a shop name customization field, initially “Sampay & Kape”, and ensure the name is displayed on the sign and title screen.
9. Add LOD / visibility / mesh simplification where necessary for mobile, and document the performance choices.

TESTS
- Walkable space remains clear; no station is blocked by décor.
- Camera can show the whole shop on a 16:9 phone layout and can zoom modestly.
- Each station receives a tap and shows the correct interaction prompt.
- Interior and exterior visuals share consistent materials and branding.
- No obvious Z-fighting, floating furniture, or overlapping counters.

DONE WHEN
The interior and exterior look like the same original cozy game, all key stations are visible and tappable, and performance is acceptable in a desktop preview.'''))

phases.append((3, 'PLAYER HELPER, CUSTOMERS & CHARACTER SYSTEM', r'''Execute PHASE 3 only. Preserve the shop layout and architecture.

GOAL
Bring the shop to life with a player-controlled helper and a small cast of memorable customers. Use original designs and diverse, respectful character styling.

IMPORTANT ASSET NOTE
The provided chibi_customer_placeholder.glb and chibi_barista_placeholder.glb are static unrigged stand-ins. Do not call them fully animated. For the actual character system, create or import original rigged models with a documented skeleton and animation clips. If a complete rigged model is not yet available, implement a temporary simple character controller using separate body parts or placeholder movement, and clearly label that limitation.

TASKS
1. Implement PlayerHelper with tap-to-move controls and a clear destination marker. The helper should walk to a selected station, turn toward it, perform a short work animation, and return to idle.
2. Implement Customer scenes with configurable profile data: name, visual variation, outfit palette, preferred service, favourite drink, patience, personality tags, and story flags.
3. Build a customer state machine: entering → queueing → ordering → waiting / sitting → receiving service → leaving happily. Add alternate states for completed combo, gentle reminder, and leaving after a fair patience window.
4. Customers must spawn at the exterior entrance, follow a valid route, stand at queue markers, sit at café seats when available, and exit without clipping through walls or furniture.
5. Use NavigationRegion3D / NavigationAgent3D only if the navigation mesh is baked and tested. Otherwise use authored waypoints for this compact shop. Pick the simpler reliable solution and document it.
6. Implement a small animation set: idle, walk, carry basket, carry cup, work, happy, disappointed / waiting. Add light secondary motion such as head turns and hand gestures. No uncanny rapid movement.
7. Create at least 6 distinct starter customers using original designs. Vary skin tone, hairstyle, age presentation, body proportions, clothing, and personality without caricature. Keep the designs family-friendly.
8. Add simple collision avoidance and queue slot reservation so customers do not occupy the same space. Prevent stuck state with a timeout and safe recovery point.
9. Customer reactions should be readable: a gentle smile, small icon bubble, or short emote. Do not use harsh angry animations or shaming language.

TESTS
- Customer follows the intended path from door to queue / seat and back out.
- Player helper moves to tapped stations and does not pass through walls.
- Several customers can queue without stacking on top of each other.
- No customer remains stuck forever; recovery path works.
- Placeholder limitations and rig requirements are documented.

DONE WHEN
A full customer visit can play from entrance to exit reliably, and the helper can move between the café and laundry zones.'''))

phases.append((4, 'CORE LAUNDRY + COFFEE GAMEPLAY', r'''Execute PHASE 4 only. This is the first full gameplay phase. Preserve all systems created in Phases 0–3.

GOAL
Implement the satisfying dual-service loop: process laundry while preparing coffee, with simple one-tap station actions and clear order progress.

LAUNDRY FLOW
1. Receive a laundry basket and order ticket.
2. Inspect the order category (everyday, delicate, bulky) and any special note.
3. Choose a wash mode: Quick, Normal, or Gentle. Start with only one or two choices; unlock the rest later.
4. Load a washer and start the cycle. The machine has a visible progress indicator and gentle animation / sound.
5. When ready, move laundry to the dryer or choose the sampayan when weather allows.
6. Fold at the folding station, package in a paper / cloth bag, and hand the order back to the correct customer.

COFFEE FLOW
1. A customer asks for a drink and the order card shows the recipe clearly.
2. Choose the right cup, brew / mix at the station, add the correct milk or topping, then serve.
3. Starter menu: Kapeng Barako, Iced Latte, Tsokolate, and Calamansi Cooler. Add a small snack option later, but do not overload the first tutorial.
4. Use a short, satisfying progress action for brewing. Do not require repeated rapid tapping or precise timing.

SIGNATURE COMBO — “KAPE HABANG ANTAY”
A laundry customer may order a drink while the machine is running. Completing both orders in the same visit grants a modest coin bonus and relationship points. The combo should feel like a thoughtful service, not a forced requirement. No penalty if the customer only buys one service.

TASKS
- Build an OrderManager that tracks laundry tickets and drink tickets separately and associates them with the correct customer visit.
- Add clear cards with customer name, requested service, status, and remaining processing time. Use friendly icons and avoid covering the world.
- Add station interaction states and prevent invalid actions (e.g. folding wet clothes, serving the wrong drink, starting an occupied washer).
- Use real elapsed gameplay time, paused correctly when the game is paused. Order timers must be tunable from data.
- Give generous early patience and only increase load gradually. Customer queue capacity must match the shop layout.
- Award coins, service quality, and relationship progress only when an order is correctly completed. Show what caused each reward.
- Add a day clock and a 4–5 minute early-game shift, but allow a paused game and accessible speed settings if needed.
- Create a clear end-of-day result screen with earnings, completed orders, mistakes (if any) phrased gently, and one next goal.
- Ensure the economy cannot soft-lock the player. There must always be a way to earn enough to continue.

TESTS
- Complete one full laundry order and one full drink order.
- Complete a combo order and confirm reward calculations.
- Attempt invalid station actions and confirm helpful guidance appears.
- Pause during machine processing; time stops and resumes correctly.
- Close a day and verify the report matches the actual completed orders.

DONE WHEN
The player can run a short day, process both services, earn coins, and understand exactly what to do without reading a manual.'''))

phases.append((5, 'TUTORIAL, FEEDBACK, AUDIO & GAME FEEL', r'''Execute PHASE 5 only. Keep the gameplay rules from Phase 4 unchanged unless a bug fix is necessary.

GOAL
Make every interaction satisfying, understandable, and cozy. Create a short skippable first-time tutorial and a polished feedback layer.

TASKS
1. Build a first-day tutorial under 60 seconds. Teach only the essential actions: accept a laundry ticket, start a wash, prepare one coffee, and serve the customer. Introduce folding and the sampayan only when the player reaches those steps.
2. Use animated arrows, gentle pulses, short labels, and one highlighted station at a time. The tutorial must be skippable, replayable from Settings, and never block a player who already understands.
3. Add satisfying micro-feedback: soft button bounce, small squash-and-stretch on UI elements, progress rings, washer bubbles, gentle steam, towel stack pop, coins drifting toward the counter, and a small “Combo!” flourish.
4. Add original or properly licensed sound effects for: button tap, washer start, water swish, cycle complete, folding, cup placement, brewing, serving, coins, customer greeting, and day-end summary.
5. Create a small set of calm original loopable music tracks or leave documented placeholders until music is supplied. Keep music and SFX on separate buses with independent volume controls.
6. Add optional haptics on supported devices for meaningful events only: order accepted, task completed, and reward received. Respect the vibration setting and device availability.
7. Add a reduced-motion setting that disables or shortens bouncing, floating particles, and camera motion.
8. Give all feedback a clear hierarchy. Never use screen shake for ordinary actions, flashing red failure states, or loud repeated alerts.
9. Ensure animations and particles are pooled or short-lived and do not create mobile performance spikes.

TESTS
- A first-time player can complete the tutorial without external instructions.
- Tutorial can be skipped and replayed.
- Every major action has visual feedback and an appropriate sound (or a documented placeholder).
- Music / SFX / vibration / reduced motion settings persist after restart.
- Reduced-motion mode removes nonessential bounces and camera movement.

DONE WHEN
The game communicates success, progress, and next actions clearly, and the first play session feels warm rather than stressful.'''))

phases.append((6, 'CUSTOMER STORIES, COLLECTION & LONG-TERM GOALS', r'''Execute PHASE 6 only. Do not add manipulative retention systems.

GOAL
Give players a gentle reason to keep growing the shop through regular customers, short character stories, a neighbourhood album, and optional daily goals.

TASKS
1. Create at least 8 regular customer profiles. Each needs an original name, visual design, personality, preferred laundry type or drink, schedule pattern, friendship milestones, and a short personal story arc.
2. Add a relationship system with visible hearts / friendship progress. Relationship progress should come from kind service, correct preferences, and occasional story choices. Avoid romance as the default mechanic; this is a friendly community shop.
3. Create a Neighbourhood Album / Journal that records each customer, their favourite order, one or more story moments, and a small keepsake illustration or icon.
4. Write concise dialogue snippets that feel natural for a fictional Filipino neighbourhood. Use warm Taglish / Filipino phrasing only where appropriate and keep text readable. Do not rely on stereotypes or generic placeholder writing.
5. Add 3 optional day goals selected from a balanced pool, e.g. complete 2 laundry tickets, serve 3 hot drinks, or finish 1 combo. Goals must never be required to survive or pay essential costs.
6. Add a clear next unlock teaser after each day: a new drink, decoration, machine upgrade, customer story, or small shop expansion. Show the actual unlock condition and progress.
7. Add a small neighbourhood map / postcard collection that unlocks when relationships grow. Each postcard should reveal a place, person, or slice of neighbourhood life.
8. Allow missed days without losing hearts, streaks, orders, or rewards. No daily login streaks, countdown pressure, or “come back now” notifications.
9. Keep the album usable offline and save all unlocked story flags locally.

STARTER REGULARS
Create distinct roles rather than copying characters from the references: e.g. an early-rising baker, a student who studies over iced coffee, a gardener with muddy work clothes, a bike repairer, a market vendor, a retired teacher, a delivery rider, and a young parent. Choose original names, details, and arcs.

TESTS
- Relationship points update only on intended events.
- Customer stories unlock once and remain unlocked.
- Optional goals can be completed without blocking core progression.
- Next unlock is always understandable and reachable.
- A player who returns after several skipped in-game / real-world days loses nothing.

DONE WHEN
Customers feel memorable, the journal rewards curiosity, and each day offers a clear but optional next milestone.'''))

phases.append((7, 'SAMPAY WEATHER & OUTDOOR DRYING', r'''Execute PHASE 7 only. Integrate with the Phase 4 laundry flow and existing save data.

GOAL
Make weather a meaningful, charming strategy choice and establish Sampay & Kape’s signature sampayan feature.

WEATHER STATES
- Sunny: clothes can air-dry on the outdoor line with a satisfying visual breeze and a modest speed / cost benefit.
- Cloudy: forecast shows a clear chance of rain, with enough warning for the player to bring clothes inside.
- Rainy: outdoor laundry is not available. The dryer remains a safe alternative. The café has a warmer, rain-cozy atmosphere and slightly increased interest in hot drinks.

TASKS
1. Create a local deterministic weather schedule per in-game day. Do not use internet weather APIs. Save the forecast / current weather state so app restarts do not randomize an active day unfairly.
2. Add a readable weather icon and forecast strip to the HUD. The player must know the day’s weather before accepting time-sensitive laundry.
3. Add wind, soft cloud movement, rain particles outside the shop windows, puddle decals, gentle reflections, and suitable ambient sounds. Keep all effects low-cost and optional under reduced-motion / low-performance settings.
4. Add a Sampayan station with hang / retrieve interactions. Clothes must visibly move from basket → line → dry / retrieved state. Use simple visual state changes or a small animation rather than complex cloth simulation.
5. When rain is approaching, show a clear, fair warning and a highlighted bring-in action. Provide enough time and do not destroy or heavily penalize an order if the player misses the warning.
6. If rain starts while clothes are still outside, make the consequence recoverable: move the laundry to a damp-but-safe state, allow another drying cycle, and show a clear explanation. Do not lose an order or charge the player unfairly.
7. Add a roofed / indoor backup rack or dryer so the player can always complete an order.
8. Balance weather so sunny / cloudy / rainy days all have advantages, not one permanently best strategy.

TESTS
- Sunny weather enables and rewards line-drying.
- Cloudy weather warns before rain and allows the player to retrieve clothes.
- Rainy weather disables outdoor line-drying but allows indoor completion.
- Interrupted rain never soft-locks an order.
- Weather and active laundry state persist correctly after app restart.

DONE WHEN
The player changes their laundry plan based on weather, understands the forecast, and feels clever rather than punished.'''))

phases.append((8, 'UPGRADES, STAFF, ECONOMY & 30-DAY PROGRESSION', r'''Execute PHASE 8 only. Use the existing balance data and save versioning.

GOAL
Create meaningful upgrades and a steady 30-day progression that always leaves the player a fair path forward.

UPGRADE CATEGORIES
- Laundry: washer capacity / cycle speed, dryer efficiency, folding station quality, extra basket, indoor rack.
- Café: improved espresso machine, extra drink recipes, cup / ingredient storage, seating, pastry display.
- Supplies: detergent, fabric softener, coffee beans, milk, cups, and optional decorations. Supplies must be replenishable through normal earned currency.
- Décor: plants, rugs, wall art, lamp styles, signage, table variations, seasonal-but-not-time-limited items.
- Staff: laundry helper, café helper, and general assistant. Each has a clear role and a manageable wage / shift cost.

TASKS
1. Create an upgrade shop with preview, cost, effect, and a clear “owned / available / locked” state.
2. Each upgrade must change either gameplay, capacity, quality, convenience, or visible appearance. Do not add upgrades that only inflate a number with no noticeable benefit.
3. Add a staff schedule and task assignment. Staff should automate a small number of tasks but never remove all player agency. Staff can be paused or reassigned.
4. Model earnings and expenses in a transparent economy. Show gross revenue, supply cost, wages, bonuses, and net earnings at day end.
5. Plan a 30-day progression curve with unlocks every few days. Provide the complete table of day, unlock, expected orders, expected revenue band, and meaningful upgrade choice in a separate document.
6. Prevent soft locks: the player must always have a basic service they can run, a way to restock essential supplies, and a minimum viable path to recover from low funds.
7. Let decorations be purchased with earned coins. Do not use loot boxes, gambling-like random rewards, premium currency, or time-limited FOMO rotations.
8. Allow player choice: for example, upgrade washer speed or café capacity first. Both routes must remain viable.
9. Tune staff wages so hiring feels helpful and not an irreversible trap. Make wages pause when the shop is closed if that is the simplest fair model.
10. Add save migration for any new upgrade / inventory / staff fields.

TESTS
- Every upgrade changes the intended value or visual object.
- The player can complete the core loop with starting equipment and without hiring.
- No progression state produces negative currency with no recovery path.
- Staff never block a station or duplicate an order reward.
- 30-day simulation shows a fair progression curve without an extreme grind.

DONE WHEN
The player has meaningful shop-building choices, staff are useful but optional, and the 30-day economy is documented and soft-lock resistant.'''))

phases.append((9, 'UI, ACCESSIBILITY & PRESENTATION POLISH', r'''Execute PHASE 9 only. Preserve all gameplay and progression behaviour.

GOAL
Create a consistent, polished, readable mobile UI inspired by the clarity and friendliness of the reference images, while retaining an original Sampay & Kape identity.

SCREENS
- Title screen / shopfront with Play, Continue, Settings, Credits.
- In-game HUD: day/time, open/close, currency, weather, order queue, goals, and quick station navigation.
- Laundry order card and drink order card.
- Station action panels for washer, dryer, folding, sampayan, coffee machine, and serving counter.
- Supplies / upgrades shop, staff screen, customer journal, decorations, pause menu, day results, and settings.

TASKS
1. Establish one UI theme with consistent rounded panels, soft borders, clear typography, friendly icon style, and a limited pastel palette. Use the provided UI icons as starter assets where they fit.
2. Rework the HUD for phone landscape. Keep important status information at top and the main station controls in thumb-friendly positions. The 3D shop should remain visible; avoid oversized permanent overlays.
3. Add safe-area support for notches, rounded corners, and gesture navigation. Test 16:9, 19.5:9, and tablet-like aspect ratios.
4. Use generous tap targets (aim 56–64 logical px where practical). Do not rely on hover, tiny drag handles, or keyboard shortcuts.
5. Add readable labels / icons together; never communicate an important mechanic by colour alone. Include text alternatives for important status icons.
6. Add settings for music, SFX, vibration, UI scale, text size, reduced motion, camera sensitivity, and confirmation before reset.
7. Ensure every modal can close predictably, back navigation works, and accidental taps do not spend currency. All purchases show cost and effect before confirmation.
8. Add a first-time onboarding helper and a “?” help button with short explanations.
9. Add translations / localization structure for English and Filipino, even if only one language is fully authored initially. No hardcoded player-facing strings inside logic scripts.
10. Profile UI draw calls and avoid rebuilding large control trees every frame. Use reusable scenes and data-driven cards.

TESTS
- All screens open and close without trapped modals.
- No labels or buttons are clipped at supported aspect ratios.
- Important interactions can be completed with one thumb and touch only.
- Text remains readable at the largest UI scale.
- Reduced-motion and audio settings persist.
- Purchases always require a clear confirmation and cannot double-charge on double tap.

DONE WHEN
The UI is consistent, mobile-readable, accessible, and never hides the stations needed for play.'''))

phases.append((10, 'QA, OFFLINE RELIABILITY & MOBILE PERFORMANCE', r'''Execute PHASE 10 only. Do not add new gameplay features unless a test requires a narrowly scoped fix.

GOAL
Stabilize the game for longer sessions and real Android / iOS devices. Report tests honestly.

TEST AREAS
1. Gameplay: order acceptance, all laundry states, all drink recipes, combo flow, customer queues, staff tasks, weather retrieval, day transition, upgrade purchases, and story unlocks.
2. Save data: fresh install, save/load, app force-close during a day, interruption during a machine cycle, app background/resume, malformed save, old save version migration, and reset confirmation.
3. Offline: airplane mode, cold start without network, and no accidental network dependency from any plugin / asset.
4. Mobile input: touch accuracy, double tap prevention, gesture conflicts, safe areas, screen scaling, orientation lock, and device pause/resume.
5. Performance: FPS, memory, draw calls, shader compilation stutter, loading time, thermal behaviour, battery use, and exported build size.
6. Stability: customers stuck in navigation, duplicate rewards, blocked stations, invisible collision walls, order timers continuing while paused, and orphaned UI panels.

TASKS
- Provide a reproducible checklist and a test build configuration for Android and iOS.
- Add debug logging behind a setting so normal players do not see verbose messages.
- Add a safe recovery path for a stuck customer / order and a save backup before schema migration.
- Profile the actual scene on a low-to-mid-range device if one is available. Reduce costly shadows, particles, transparent layers, and excessive simultaneous animations.
- Use object pooling for repeated visual effects and reuse customer scenes where appropriate.
- Run a simulation of at least 20 in-game minutes, then do a real 20-minute playtest with no crash or stuck state.
- Prepare a small friend-test script with questions about clarity, pacing, enjoyment, customer behaviour, and which upgrade they wanted next. Do not collect personal information that is not needed.
- Separate verified results from tests that could not be run. Never say “tested on iOS/Android” unless it actually was.

TEST DELIVERABLES
- `docs/QA_TEST_PLAN.md`
- `docs/KNOWN_ISSUES.md`
- A table of device / OS / resolution / renderer / FPS / result when actual device data is available.
- Exact steps to reproduce each open bug.

DONE WHEN
A tester can play for 20 minutes, close and reopen the app without losing progress, and complete the core gameplay without crashes, stuck customers, or duplicate rewards.'''))

phases.append((11, 'RELEASE PREPARATION — GOOGLE PLAY & APP STORE', r'''Execute PHASE 11 only. Before giving platform-specific instructions, check the current official Godot 4.8 export documentation, Google Play Console requirements, and Apple App Store / Xcode requirements. Use official sources and state the date checked. Requirements change, so do not rely on old assumptions.

GOAL
Prepare a release candidate for an offline Android and iOS cozy game. Do not submit or publish anything on my behalf.

TASKS
1. Verify the current Godot 4.8 Android and iOS export workflow and required SDK / JDK / Xcode versions from official documentation.
2. Guide me through Android export templates, application ID, version code, version name, icon, signing keystore, release AAB, and internal testing track. Do not ask me to paste passwords or private signing keys into chat.
3. Guide me through iOS export using a Mac and Xcode: bundle identifier, signing team, provisioning, icons, launch screen, device test, and archive/export. Keep credentials private.
4. Create original store assets: app icon, feature graphic, phone screenshots, short description, long description, keywords, and a short trailer storyboard. Use actual game screenshots, not mockups presented as gameplay.
5. Draft a privacy policy appropriate to the actual app. State clearly what data is collected (ideally none beyond local save) and do not invent policies or SDKs that are not in the project.
6. Help answer age rating / content questionnaire based only on actual game content. Do not guess answers.
7. Check app size, performance, offline launch, crash behaviour, accessibility, permissions, and platform-specific requirements.
8. Keep ads, analytics, subscriptions, and in-app purchases disabled unless I explicitly approve a later design and implementation.
9. Prepare a final release checklist and a rollback / hotfix plan.
10. Clearly distinguish completed export files, build steps that I must run on my machine, and store approval steps that only the account owner can perform.

TESTS
- Signed Android AAB installs and launches on a real test device.
- iOS archive / test build installs through the supported Apple test workflow on a real device.
- App opens and plays offline.
- Save data persists after force close and update test where feasible.
- Store listing assets and policy statements match the actual build.

DONE WHEN
The game is prepared for internal testing on both stores, with current official requirements checked and a truthful release checklist. Store acceptance cannot be guaranteed by an AI assistant.'''))

for num,title,body in phases:
    fn=D/f'PHASE_{num:02d}_{title.upper().replace(" ","_").replace("&","AND").replace("—","-").replace("/","_")}.txt'
    fn.write_text(f'SAMPAY & KAPE — PHASE {num}: {title}\nGodot 4.8 · Android + iOS\n\n{body}\n\n\nPASTE ORDER\n1. Paste MASTER_RULES.txt first.\n2. Paste this complete phase prompt second.\n3. Attach the latest project ZIP and relevant error screenshots.\n4. Do not move to the next phase until this phase passes its Done When checklist.\n',encoding='utf-8')

all_text = '# Sampay & Kape — AI Build Prompts, Phase 0 to 11\n\nGodot 4.8 · GDScript · Offline Android and iOS\n\n## How to use\n\n1. Start a new AI chat and paste `MASTER_RULES.txt`.\n2. Paste only the phase prompt you are currently building.\n3. Attach your latest project ZIP and screenshots / logs.\n4. Test the phase before proceeding. Keep a backup after every completed phase.\n\nThe complete prompt text is stored as separate `PHASE_00...PHASE_11` files in this folder for easy copying.\n\n## Phase index\n\n'
for num,title,body in phases:
    all_text += f'- **Phase {num}: {title}** — {body.splitlines()[1].strip() if len(body.splitlines())>1 else ""}\n'
(D/'ALL_PHASES_INDEX.md').write_text(all_text,encoding='utf-8')

# Root README
readme = r'''# Sampay & Kape — Godot 4.8 Starter Pack

An original cozy 3D laundry shop + coffee shop starter kit for Android and iOS.

## What this pack includes

- **21 original GLB models**: two-zone shop shell, storefront façade, blank shop sign, 3 washer / dryer variants, folding station, laundry basket, detergent bottle, drying rack, hanging laundry, espresso machine, café counter, takeaway cup, café table, café chair, service bell, potted plant, supply shelf, and two chibi character placeholders.
- **13 PNG UI icons** for washer, coffee, basket, hanger, towel, coin, heart, star, shop, goals, staff, journal, and settings.
- **4 PNG textures** for warm wood planks, mint / cream floor tiles, soft linen, and mint wall panels.
- **Godot preview project** with an angled interior view and a separate storefront preview.
- **Phase 0–11 AI build prompts**, master rules, and an asset manifest.

## Visual direction

The art uses a warm pastel palette, rounded toy-like forms, gentle lighting, and a friendly small-shop mood. It is an original Sampay & Kape design. The supplied screenshots are treated only as broad mood references; their exact branding, UI, characters, and artwork are not copied.

## Open in Godot

1. Extract the ZIP to a folder you can edit.
2. Install / open **Godot 4.8**.
3. In the Project Manager choose **Import** and select the extracted `project.godot` file.
4. Let Godot import the `.glb` and `.png` resources.
5. Open `scenes/main.tscn` and press **F6** to run the interior preview, or press **F5** to run the configured main scene.
6. To view the exterior, open `scenes/storefront_preview.tscn` and press **F6**.

The interior preview contains a simple OPEN SHOP / CLOSE SHOP visual toggle. It is not yet the full order-management game. Build the real gameplay by following the phase prompts in `docs/`.

## Important character note

`chibi_customer_placeholder.glb` and `chibi_barista_placeholder.glb` are **static, unrigged placeholder meshes**. They are included to establish scale and visual direction. They do not contain a skeleton, skin weights, or animation clips. Phase 3 instructs the AI to create / import a proper rigged cast or use a temporary, clearly labelled movement solution until that is ready.

## Asset use and license

All models, icons, and textures in this starter pack were procedurally created for Sampay & Kape in this task. No third-party model or texture packs are included. You may use and modify these included assets in your Sampay & Kape project. The included assets are not a claim that the entire finished game is complete or that a platform store will accept it.

## Included source

`build_assets.py` generates the starter GLB models, textures, and icons. Keep it with the project if you want to regenerate the visual pack. The generated files are already included under `assets/`.

## Current limitations

- This is a **starter asset pack and preview project**, not a fully playable finished game.
- No final rigged / animated character set, production soundtrack, finalized sound effects, complete particle system, full order systems, or complete mobile export builds are included yet.
- The Godot project could not be run in the Godot editor in the generation environment because the Godot executable was not available. Import and runtime verification must be done in Godot 4.8 on your computer.

## Build sequence

Paste `docs/MASTER_RULES.txt` into your AI chat first, then paste one `docs/PHASE_00...PHASE_11` prompt at a time. Attach the current project ZIP and fix all reported issues before moving on.
'''
(R/'README.md').write_text(readme,encoding='utf-8')

# Basic file integrity report
print('Prompts written:', len(list(D.glob('PHASE_*.txt'))))
print('Docs written:', len(list(D.iterdir())))
