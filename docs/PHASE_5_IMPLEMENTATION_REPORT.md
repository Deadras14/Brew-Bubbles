# Phase 5 — Implementation Report (`Sampay & Kape`)

## Systems Implemented
1. **SettingsManager (`res://scripts/systems/settings_manager.gd`, Autoload):** Persists `master_volume`, `music_volume`, `sfx_volume`, `ui_sounds_enabled`, `vibration_enabled`, `reduced_motion`, `reduced_particles`, and `tutorials_disabled` offline in `user://sampay_kape_settings.json`.
2. **AudioManager (`res://scripts/audio/audio_manager.gd`, Autoload):** Creates `Master`, `Music`, `SFX`, and `UI` audio buses, plays pooled SFX (`pool=8`) with `60 ms` anti-spam cooldown, loops original daytime music, pauses/resumes with app lifecycle, and degrades safely on missing files.
3. **HapticsManager (`res://scripts/feedback/haptics_manager.gd`):** Optional light mobile vibration (`18 ms` tap, `28 ms` complete, `45 ms` combo) gated by `SettingsManager.vibration_enabled` and `OS.has_feature("android" / "ios")` with safe desktop no-op.
4. **UIMotion (`res://scripts/feedback/ui_motion.gd`):** Reusable Tween button press/release bounce (`0.08 s` / `0.14 s`) and card/panel fade-in (`0.20–0.22 s`) that automatically simplify under `reduced_motion`.
5. **FeedbackManager (`res://scripts/feedback/feedback_manager.gd`):** Presentation-only VFX bound to authoritative `OrderManager` signals (never mutates currency or order state):
   - Washer bubbles (`CPUParticles3D`), dryer warm-air motes, hot coffee steam, iced coffee cool sparkle, and one-shot completion sparkles.
   - Deduplicated flying coin rewards (`order_id`) and `"★ Laundry + Kape Combo! ★"` celebration banner.
   - Automatic emitter cleanup on completion, cancellation, day end, or app pause.
6. **Event-Driven TutorialOverlay (`res://scripts/ui/tutorial_overlay.gd`) & SettingsPanel (`res://scripts/ui/settings_panel.gd`):**
   - Advances on real `OrderManager` events (`order_created`, `wash_started`, `dry_started`, `coffee_brew_started`, `order_served`, `combo_completed`), never creates fake orders, supports Skip and Replay from Settings.

## Effects Budget Table

| Effect | Max Simultaneous | Particles / Emitter (Full) | Particles / Emitter (Reduced) | Lifetime | Fallback Behaviour |
|---|---|---|---|---|---|
| Washer Bubbles | 4 (1 per washer) | 10 | 4 | 0.85 s | Stops cleanly on pause/cancel |
| Dryer Warm Air | 2 (1 per dryer) | 10 | 4 | 0.85 s | Stops cleanly on pause/cancel |
| Coffee Steam / Cool Sparkle | 1 (espresso) | 10 | 4 | 0.85 s | Stops cleanly on brew complete/cancel |
| Completion Sparkle | Transient (one-shot) | 6 | 0 (skipped in reduced motion) | 0.45 s | Text + audio status cue remains |
| Flying Coin Effect | Bounded by served orders | 1 icon + label | Fade-only (no flight) | 0.58 s | Coin counter updates directly from `GameState` |
| Combo Banner | 1 | 1 panel | Instant show (no tween) | 1.60 s | Status banner text always updates |
