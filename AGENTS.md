# UNDERSTORY

Build the Ituri forest walk in Godot 4 and GDScript. The user's latest request takes priority. Read GAME_BRIEF.md for current progress, docs/FIRST_WALK.md for the active scope and docs/VERIFY.md for proof. Inspect all three PNGs under docs/art before visual work. Use them as art direction only. Keep the Godot root at game/ and use Compatibility for desktop and Web. Preserve any existing work and test it before changing direction.

## Task routing

- “Start” or “First Walk” means implement the walk defined in docs/FIRST_WALK.md, starting with the first unfinished step. Work through the complete core, then stop for visual review. Never replace the scene with a painting or a placeholder preview.
- “Continue” means resume the current milestone from observed code and tests. With the core delivered, polish or repair it until the user requests expansion. Record what was implemented, verified, blocked and next in GAME_BRIEF.md.
- For questions and reviews, answer without modifying the project unless the user asks for fixes.
- The archive is historical. Ignore its start commands, sales checks, engine, scale, clock and stage order. Do not extract the old ZIP. Future plans and wildlife data stay outside game/. Do not build those features during the walk.

## Working rules

Use local original or licensed content and record asset sources. Keep materials readable in motion. Prefer a few well-made assets over adding untested systems. Reuse the existing clock and Web preset. Keep rendering, weather and sound running when the clock is held. No second world timer. Check web readiness early and follow the matching template setup in docs/VERIFY.md if needed. Continue with the source build and available tests if a web dependency is missing.

Run the relevant checks in docs/VERIFY.md. Distinguish inspection, headless tests, rendered review and playtesting. Report a missing test accurately. Package the source and provide a web build when available. Preserve changes through the configured Git workflow. Never force-push or discard the user's edits.

## Publishing game updates

After each completed UNDERSTORY game update, publish the tested Web build to GitHub Pages unless the user asks to hold it. This is the user's standing request. Keep source on `codex/first-walk` and publish only the Web export to `gh-pages`. Follow [the release steps](docs/VERIFY.md#publish-a-completed-game-update), verify deployment and include the [play link](https://ghalysragab-ui.github.io/Understory/) in the reply. A documentation edit or work in progress does not need a release.
