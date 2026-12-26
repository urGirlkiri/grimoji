---
title: Grimoji
author: kiri
description: A cross-platform game inspired by Candy Crush. Instead of crushing candy, you createemojis !! Matching 3 💧 = 🌊 and also reactions if you match 🔥 near 🌊; for example, instead of clearing the emojis, they transform into 🧂.
---

## TOTAL TIME: XXX HOURS

## Journal 0 | Update

It'd take forever to mention what i've already done and what i plan to do. All i can say is this submission continues from [Version 0.4.1](https://github.com/urGirlkiri/grimoji/releases/tag/v0.4.1) :)

## Journal 1 | Release pipeline | December 8th | ~4 hours

Release Workflow Before: ![Old release workflow graph](assets/journals/release-workflow-before.png)

Artifacts Before: ![Previous GitHub release assets](assets/journals/release-assets-before.png)

Spent a chunk of the afternoon on research before touching the repo, figuring out how to actually ship a Windows executable, that one with the .exe extension. The idea was good, but the mechanics not so much: flutter has no native .exe compiler, and worse, `flutter build windows` output won't even launch on a clean machine because `flutter_windows.dll` needs the `MSVC runtime`, so `vc_redist` has to be bundled alongside the exe.

You can see how this is a hustle.

The current `.msix` works but it's only for store submissions and an exe is more user friendly and clinical, so i dug further.

I came upon a guide, basically all i had to do was set up Inno [windows/installer/grimoji.iss](windows/installer/grimoji.iss), the Windows equivalent of the installer packages other platforms get. Once the `.iss` was wired into the [release workflow](.github/workflows/release.yml), I split the workflow into parallel per-platform builds feeding a single release job.

Why?

Honestly it's more pleasing to see many jobs running at once than just clustered into one giant job.

Ofc, there were additional technical benefits like:

- way faster wall-clock time since platforms build in parallel instead of queuing behind each other
- one platform failing doesn't kill the rest, and i can rerun just the broken platform instead of the whole pipeline, which saves time
- each platform gets its own runner (windows builds on windows-latest, linux on ubuntu) instead of one runner cosplaying as all of them, pretty cool
- the release job only fires once every platform succeeds, so a half-broken release can't ship

Then i realized that my refactor created a loophole that made tests only run before the android job, which meant a bug would be caught in the android release but it would still ship to other platforms, which destroys the purpose. The fix was simple, make test its own job that runs immediately after the new version check, so every platform gates on it.

Then to silence some annoying linters, i excluded the generated platform dirs from the analyzer so it stops choking on them.

Still unknown: the new parallel pipeline hasn't been validated end-to-end on a real version bump yet.

Release Workflow Now: ![New release workflow graph](assets/journals/release-workflow-now.png)

---

## Journal 2 | Punch lands on the impact frame | December 8th | ~2 hours

Evening session, just playtesting. The punch powerup felt off: the glove animation played, then ~300ms later the tile exploded, but the punch sfx fired after the glove had already landed.

Which was odd.

The problem was timing.

For it to feel like a real punch, the glove hitting the tile, the punch sfx and the puff all have to land on the same moment. Instead they were stitched together with a blind delay, so the sound was always disconnected from the actual hit.

I didn't know the solution until i checked how i wired blood drop and then i noticed the blood drop landing fires its sfx on the exact impact frame, so i rewired punch the same way: an `onPowerupImpact` callback now fires the punch and poof the frame the glove connects.

Way more satisfying.

A few more playtest rounds after that, got tired, called it a night.

![The Glove powerup](assets/journals/the-glove-powerup.png)

---

## Journal 3 | Battle-testing the pipeline | December 9th | ~3 hours

While editing my first journal i finally decided to test the workflow for real. Journal 1 already admitted it: hasn't been validated on a real version bump yet. So i fake-bumped the version and pushed.

Turns out my hunch was right.

The new graph lit up for real, then failed almost immediately. Android broke in two spots: the gradle wrapper was too old for what the runners pulled, so i bumped it to 9.5, and then jdk 21 needed its own fix in the workflow.

Classic pipeline stuff.

The graph is pretty but the runners are ruthless.

While i was in there i made the version check auto healing. It used to only compare git tags, so if a tag existed but the actual github release was gone or died halfway through, the workflow would skip that version forever. Now it asks the github api whether the release for that tag actually exists, and an orphaned tag just gets released again with a warning.

It went green eventually.

The "now" graph in Journal 1 is from that run.

---

## Journal 4 | The juice pass | December 9th | ~2 hours

Small polish session.

The punch felt about 95% right after yesterday but the punch sfx still fired on impact, which is technically correct but viscerally late: the glove is already out of sight by then and it reads more like an echo than an instant hit.

Now [punch.dart](lib/features/level/widgets/footer/powerups/punch.dart) fires the sfx ~190ms into the [fly animation](lib/features/level/widgets/overlays/punch_animation/animation.dart) instead, so it carries through the flight and lands exactly on the hit.

This creates the illusion of an instant knockout. Smoothest juice in the game right now.

Also bumped the [daily claim notification](lib/services/notifications/daily_claim.dart) to high importance and swapped the status bar icon to `@drawable/ic_launcher_monochrome` in the [notification service](lib/services/notifications/index.dart), android was showing the full color launcher icon and it looked off. Fun trap: android locks a channel's importance once it's created, so raising it meant minting a new channel id, hence `daily_claim_reminder_v2`.

Housekeeping while i was at it: migrated all the material imports to the new `material_ui` package.

![The glove flying over the board mid-punch](assets/journals/punch-glove-flight.png)

---

## Journal 5 | Board lifecycle bugs | December 9th | ~4 hours

While playing the game on my ipad i noticed two bugs that i had to record and relay, only then did i finaly notice the cause n effect.

First: the level was secretly restarting itself. Board refills could re-enter [`startLevel`](lib/features/level/state.dart), so a level that was already running would suddenly replay the music and the initial drop like it just booted.

Which is not a feature.

There was no guard at all, so the fix was a `_hasStarted` flag. `startLevel` runs once per level instance now, refills can knock all they want.

Then the late night one.

Cascade refills looked wrong and for a while i couldn't say why. Turns out incoming tiles dropping from above the board and surviving tiles sliding into cleared slots were animating in different rendered phases, so they visibly started at different times.

The solution was moving the incoming tiles into the same phase in [settlement](lib/features/match/processors/settlement.dart) and now the whole board falls together like it should.

![The cascade trigger](assets/journals/cascade-refill-seam.png)

---

## Journal 6 | The blood splatter autopsy | December 15th | ~6 hours

Another late night audio session.

Started with small annoyances from a playtest. Line clears were too loud. Not in volume, in spam: one whoosh per cleared line, so a good clear sounded like a windstorm. Now it plays once per batch.

The announcer also went quiet during ufo beam drains, right when it should've been celebrating, so i kept it sounding through them.

Silenced some noisy logs while i was in there.

Then i tried the blood drop and the real bug showed itself: the whoosh on its cross clear landed way too late, sometimes not at all.

Cause one, sequencing: the code waited for the whole drop+burst animation before firing the clear, so the whoosh landed ~750ms after the splat. Moved it to fire on the exact impact frame, like the glove punch.

Cause two, the asset itself: a few silent milliseconds were baked into the end of `blood_splatter.m4a`, so anything queued behind it waited on a silent file to finish. Trimmed the dead air, now the splat lands right on the impact frame.

![Trimming the dead silence off the end of sfx](assets/journals/blood-splatter-silence-trim.png)

Cause three, doubles: blood's cross clear stacked its whoosh on top of the game's shared line-clear whoosh, so every blood drop sounded twice. Blood now skips the shared one and plays its own. A stray swipe sound hiding in the same path got evicted too: a drop landing is not a swipe.

And one visual on the way out: the blood tile now vanishes into the barberpole as the cross clear starts, so the split illusion reads clean.

After a few rounds of moving the splat between trigger and impact, the final combo: trimmed splat and whoosh together on the impact frame, beams a blink later, nothing else. Sounds like it should've sounded all along.

---

## Journal 7 | Stinky smoke | December 15th | ~1 hour

Came back midday for some visual juice. The poop emoji was just sitting there being a static poop, so now it leaks a stinky green smoke rising off it, custom painter on the tile vfx layer.

First version looped the smoke forever, which made the whole board look like it was simmering in green smoke. Made the poop shoot off a one shot burst when it appears.

Something like the first time you notice the stink.

![The poop emoji leaking stinky green smoke on the board](assets/journals/poop-stinky-smoke.png)

---

## Journal 8 | Powerup sfx timing | December 15th | ~3 hours

The morning's autopsy left me with a pattern: fire the sound on the animation event, not next to it. So i went down the footer powerups and gave each the same treatment.

UFO first.

Its sfx ran on a fixed timeline, so the abduct zap and the ship's departure were always a little off from what was on screen. The beams now fire their own sounds at the moment they actually land, and departure waits for the last beam's hover to end before the fly-away sfx goes.

Then i went further and swapped in a better abduct sound, and while i was in the animation i made the beam retract upward carrying the abducted emoji instead of just blinking out.

Now it looks like a more intentional abduction.

Then the wheel roll.

The roll was a fixed-length clip which always made its sfx cut before it walked over the final emoji in its path. The audio controller learned loops for this: the roll now plays until the wheels actually finish touching emojis, then stops.

Black hole got the funniest one: a swallowing glug. It also spins along with whatever it's swallowing now, so the whole thing reads like an actual gulp instead of a tile silently blinking out of existence.

Last, cascades.

Combos sounded identical every step, flat and unsatisfying even during huge combos. Now, the sfx player can take a playbackRate, and each cascade step pitches the combo chime up a notch, capped before it gets annoying.

Long chains finally sound like they're escalating which is more satisfying.

Closed out by pulling the end-of-frame waits into a timeout safe util in [frame.dart](lib/utils/frame.dart), mostly so tests stop flaking on them.

![GAME FEEL](assets/journals/game-feel.png)

---

## Journal 9 | The honest skip button | December 15th | ~4 hours

Started with a ghost bug: the pause dialog flashing for a single frame every time a level loads.

Traced it to a lifecycle quirk.

Desktop flutter fires a transient `inactive` during window init, the handler paused instantly, `resumed` unpaused right after, and the dialog popped in and out of existence. The fix was a 500ms debounce: real alt-tabs still pause, startup blips get cancelled by the resume that always follows them.

Then the punch refused to make a sound, and the file was the criminal all along.

`punch.m4a` shipped as 24kHz mono, a format some platforms just won't decode. Every play call succeeded and nothing came out of the speakers. Re-encoded it to the same AAC-LC 48kHz mono as `poof.m4a`, the format family every working sfx already lives in.

Then i rewired poof timing to the blood-drop pattern anyway. The glove animation marks its own frames, so the punch sfx now fires mid-flight as the glove closes in and the poof lands on the exact impact frame the moment it connects. Before it was a blind delay after the animation ended.

Then tests reminded me why i have tests.

Ten failures, all the same story: the new `endOfFrame` waits hang forever under `fakeAsync` because fake clocks don't pump frames. That's what `waitForEndOfFrame`'s 100ms timeout is for. Real app gets the frame sync, tests fall through. One failure was different, a stale test asserting tile coordinates mid-pipeline, when `applyGravity` now deliberately leaves survivors' coords stale as their fall start position. The test asserts after `triggerInitialFall` now. Same invariant, correct phase.

Then the headline.

Skipping fever used to mean "abort and take whatever score exists". Every undetonated bomb and unplayed sweep just vanished into the void.

Now skip means "finish fast, silently".

A `skipVisuals` flag turns every delay and frame-wait into a no-op, so the whole remaining sequence (bombs, cascades, ghost dives, pole clears, every collected emoji and combo point) computes in milliseconds and the win lands with the real final stars instead of whatever the score happened to be.

Two suppressions made the skip actually quiet: `suppressSfx` on the audio controller so twenty sounds don't compress into a machine gun rounds, and gating the ghost and wheel spawns so nothing animates over a board that's already fastvforwaded.

![GAME FEEL](assets/journals/game-feel.png)

---

## Journal 10 | The comet that studies the board | December 16th | ~6 hours

Started as an audio ghost and ended with a meteor.

First the ghost: the blood drop's splatter + whoosh went silent again and everything looked right. Asset on disk, mapping correct, the callback chain firing all the way to `playSfx`.

Still silence.

The answer was a dumb `switch`. It only had cases for 1, 2 and 3 cleared lines. Blood's own cross clear is 2, but let a ghost beam or a second pole drain in the same sweep and the count hits 4. No case matched, no whoosh, nothing. Bonus bug: the switch lived inside the per-event loop, so it asked for the same whoosh once per event and the cooldown quietly ate the repeats. Hoisted it out, gave it a `default` → strong whoosh, and wrote a repro test recording every `playSfx` call so the missing sound can't be argued with.

Then the comet itself, the last unwired powerup in the footer.

It works like the UFO, no tile tap, the powerup studies the board and picks where to dive. `CometAnalyzer` scores every possible 3×3 center: target emojis weighted highest, intrusives and unmatchables next, collectible powerups penalized, off-board cells taxed.

It dives where the blast hurts most, and it fires itself: no tap needed, same auto-fire path the ufo beams use.

![The UFO beam path the comet's auto-fire mirrors](assets/journals/ufo-aligned-beam.png)

Then the dive itself launches from whichever top corner gives the longer diagonal run, so a right-side target gets the comet from the left corner and the streak stays a streak. Flight is `easeInQuad`, so it starts slow and falls into the impact like gravity is actually pulling it.

![The comet streaking diagonally toward its target](assets/journals/comet-diagonal-dive.png)

Turns out the comet doesn't face down-right like i assumed. Its head sits bottom-left in the viewBox. That's why it needs `travelAngle - 3π/4` to face where it's going, and why it kept landing half a tile past the target: the head leads the center by ~55% of its size. Pulled the draw position back along the travel vector so the head lands, not the center. Plus a cos/sin typo inside that correction, because of course there was.

Then the bug that earned its own paragraph.

Paused the game mid-dive, come back after a while, and the board is riddled with literal holes. The animation keeps ticking under the pause dialog, so the impact frame marked the blast tiles, `cometTile` ran, and its first line was `if (isPaused) return`. It bailed, the settle never ran, nine tiles stayed exploded forever. The fix wasn't guarding harder, it was waiting: every powerup now goes through `_waitIfPaused` instead of early-returning. Same latent bug lived in punch, blood, test tube and the ufo beams, and blood and test tube were worse since they set `isProcessing` at impact, so bailing meant a soft-locked board not just a hole.

All wait now.

The fire pass is where it stopped being a falling emoji. Sparkles trail off the tail, two particles a tick at the head, light gravity so they float and fade behind it. Fire puffs ramp up the closer it gets, so it visibly ignites on approach.

![Sparkles trailing off the comet's tail mid-dive](assets/journals/comet-sparkle-trail.png)

The comet and every blast tile also heat up through an amber→red tint, and during the hot window the eight ring tiles get shoved outward like the shockwave is already pushing them.

Two more corrections before the final look. The "flash" particle rendered as a giant yellow blob because the particle size is a radius not a diameter, deleted it and let the tiles flash directly. And blast tiles shouldn't each puff, that's the per-tile poof i explicitly didn't want, so a `cometConsumed` flag shrinks them out the moment the smoke lands, same trick the ufo abduction uses. The smoke itself is the poop's blurred painter repainted in browns and ember.

![Fire debris and smoke columns where the blast landed](assets/journals/comet-ember-debris.png)

The trailer caught a gap too: it simulates a tile tap for every powerup, which auto-fire ones never ask for. Comet and UFO now take the no-selection path hourglass already used.

![The board after the comet: blast zone cleared, ember marks cooling](assets/journals/comet-blast-aftermath.png)

---

## Journal 11 | Another round with release workflow | December 16th | ~10 minutes

Bumped the version and the pipeline fought back again.

This time almost everything went green except for the windows exe that never made it to the releases. Inno was saving `windows-setup.exe` somewhere the release wasn't looking.

I made two fixes: point Inno's `OutputDir` straight at the workspace, and turn on `fail_on_unmatched_files` so a missing artifact fails the release loudly next time instead of shipping without it.

![The releases](assets/journals/release-assets-missing-exe.png)

---

## Journal 12 | Game bailout | December 16th | ~15 minutes

Quitting a level used to be an outright loss, even if you already collected stars and just wanted out. Now quitting with at least one normal star routes to victory with whatever you collected.

Also fixed the powerup instructions on wide screens: the overlay was pinned top and bottom, so the instructions stretched across the whole side panel and floated mid-air.

After removing the bottom pin, they now sit where they belong.

![The powerup instructions card](assets/journals/powerup-instructions.png)

---

## Journal 13 | The pot that ate its own pile | December 17th | ~1.5 hours

On desktop the cauldron fills the way a pot should: emojis drop in, bounce off each other, stack up into a pile. My ipad does it too.

On android the same ~160 emojis flatten into a pancake at the bottom.

![The ~160 emojis flattened into a pancake](assets/journals/cauldron-pancake.png)

Blamed my low end android at first. Then the emulator did the same thing, on hardware that isn't low end at all.

So it's not the phone.

The flame engine steps physics once per rendered frame and gives it however long that frame took. On a smooth machine every step is a tiny nudge and the pile settles gently.

On a struggling one each frame is a bigger jump, and ~160 bodies all touching each other get kicked forward in giant strides instead of small nudges. They tunnel, they overlap, they compact.

![The pile compacted into the bottom curve](assets/journals/cauldron-pancake-compact.png)

The fix: never let physics take whatever time the frame happened to take. The world now steps in fixed 1/60-second chunks and only catches up five steps at a time, so android gets the same small nudges linux was getting all along.

Finally, a pot instead of a pancake.

![After the fix](assets/journals/cauldron-fixed-full-pile.png)

---

## Journal 14 | Android sounds, ugh | December 17th | ~3 hours

Android is really a pain. Audio plays correctly on other platforms but on android it doesn't work well.

Blood drop lands. Sometimes splatter, sometimes whooshs, sometimes neither. Never the full sequence that worked on other platforms. I thought it was my phone but the emulator running on my laptop was doing the same.

So it was definitely not a device issue and most likely engineering issue discussed by machines with more computing power.

The logs insisted everything was fine: both sound calls firing, right files chosen, assets bundled and valid AAC files. So the question moved from "did the callback run" to "what are the android players actually doing" cause at this point the issue had to be software.

Took some wrong turns first. I thought maybe the sfx were playing fast but after changing it nothing happened.

Turned out the answer was hiding in the plugin.

Players copy the default audio context the moment they're created. That made the sfx players unreachable since their context was never considered. Still don't know why it worked elsewhere, maybe it's wired differently. But the fix is universal.

I applied the context to every player directly and made playback wait for it. One-shot sfx now stop the old clip, prepare the source, set volume and rate, then resume.

After retesting, everything sounds right.

There's still one problem though: the emulator sometimes looks like it fast-forwards board visuals. Maybe the laptop is getting old.

A problem for another night.

---

## Journal 15 | Comet aftermath | December 17th | ~1 hour

I noticed something odd in a playtest: after a blast, parts of the board just wouldn't settle. Gaps stayed open with tiles hovering above them.

Gravity's collapse pass only counted tiles marked for destruction, so anything abducted, swallowed or destroyed by comet still read as occupied. The solution was simple: treat every consumed tile as empty. Now the board pushes down to cover the gaps as it should.

The rest were minor visual fixes.

---

## Journal 16 | Quality Gaming | December 17th | ~2 hours

Claiming your daily dice mid-game used to kick you out of the level to go collect it, then you had to find your way back. Now it claims right in place and a snackbar confirms it landed.

No leaving the board or cauldron, yay!

While i was in the footer, fixed the powerup selection plaque overflowing its box.

Then the best one: the accumulator from this afternoon got its fix. It was assigning instead of adding, which meant leftover frame time got thrown away every frame.

Now it carries forward, so drops in the pot feel smoother.

![Daily reward notification over a live level](assets/journals/daily-reward-notification.png)

Edit: except the in-place claim wasn't quite true. While trying to take a screenshot, tapping the notification mid-level, sent me to the market anyway. The in-game check was comparing the live path against the route pattern, so `/map/play/3` never matched `/map/play/:level`. Only the routes without parameters were actually being caught. So i swapped it to check the matched route's name instead.

Edit(Again): InGame Daily claim now works, yay!

![Claimed +15 Dices snackbar over a live level](assets/journals/dice-claim-in-game.png)

---

## Journal 17 | Over to the cauldron | December 19th | ~3 hours

Finally completed match-3 mechanics, i wanted to also make the mascot live but my drawing skills are a bit rusty so i'll have to postpone that part.

This means i only have one area to focus on: The Witch Cauldron, finally.

💧 + 🔥 = 🌬️
💧 + 💧 → 🌊

Nothing fancy, just setting up the merge mechanics and juice. Later i'll add proper progression rules and yada yada.

At first the game scanned the whole pot for merge pairs every step. Worked, but clunky.

So detection moved onto the emojis themselves: two bodies that form a pair and touch get flagged, drift toward each other, and after a short fuse they merge right where they met. One becomes the other, mid-pile.

A fused 🌊 also takes real space in the pile now, and the outside penalty accounts for merges too.

![Cauldron piled with merged windss](assets/journals/cauldron-merge-pile.png)

---

## Journal 18 | Refactor | December 19th | ~3 hours

Before the pot could get juicier, it needed a cleanup.

The cauldron game class had grown into one file doing everything: dropping, scoring, merging, all crammed in the same place. Touching one thing meant scrolling past three others. I faced the same challenge when i was writing match-3 and it cost me when the file was already big.

So this time, i split it. The class moved into core, dropping became its own `EmojiDropper`, scoring became a `ScoreTracker`, merges became a `MergeManager`.

Each piece owns one job now.

And the payoff was instant.

I wanted to juice up the cauldron with sfx, particles and score popups. After the split, adding them was easy to reason about.

![Refactored CauldronGame ](assets/journals/cauldron-refactored-class.png)

---

## Journal 19 | Merges you can hear and see | December 19th | ~1 hour

Stayed in the pot a little longer for the feedback layer.

A merge needed to feel like an event, not two emojis quietly becoming one. So the burst particles now fire on the fusion itself, a floating popup shows what the merge earned, and every fuse plays its own sfx.

Also added a new rule while i was in the rules file: 🔥 + 🔥 = 💥, with an amber accent, just for the fun of it :).

![Fires fusing](assets/journals/fire-merge-popup.png)

Then i removed the smile emoji from the spawnable list to make testing easy.

And that's another version.

Edit: the windows exe finally made it through. There it is ;)

![Release assets including windows-setup.exe](assets/journals/release-assets-with-exe.png)

---

## Journal 20 | Cauldron Rank | December 19th | ~2 hours

Wouldn't it be better if you actually saw yourself progressing as you play?

The cauldron home already had mock ranking cards. Now alongside the five mocks there's a sixth: yours.

Own avatar, own display name, own best score, sorted into position.

![Ranking strip with the player card at sixth place](assets/journals/cauldron-ranking-strip.png)

Beat Sir Galen's 980 and you're no longer last.

I almost shipped it with an in-memory best score, but one restart and your rank evaporates.

Not it.

So the best score went into the profile with the rest of the progress data, only writing when you actually beat your best.

Right when i thought it was done, the gaps started showing up one by one.

Quitting mid-game never recorded anything, only game over did.

Fix: Now every exit path counts, even force stopping.

The ranking row never updated because it only read score on first launch. So i switched to watching the profile, now it rebuilds the moment the record lands.

And the 🗿️ in-game high score sat frozen at the old best. Now once you pass it, it climbs with you live and turns cyan.

Edit: crimson is better here

![Score plaque with the moai high score matching the live score in crimson](assets/journals/high-score-crimson.png)

Game over got a NEW HIGH SCORE banner too, computed from the best before recording, not after.

![Game over screen with a NEW HIGH SCORE banner](assets/journals/new-high-score-banner.png)

Then i also thought about a little extra detail. Right now no matter how bad you are, your rank is fixed at 6th. But what if there were hundreds of players?

You'd need to scroll all the way to the end.

Solution: show the top five, an ellipsis, then your card at your real rank.

![The ellipsis pinning the player card after the top five](assets/journals/ranking-ellipsis-you.png)

Edit: maybe i'll also show the ones ranked right below you, for extra motivation ;) i mean, if you have a bad rank :}

---

## Journal 21 | Freezing the fever skip | December 20th | ~1 hour

Something that's been bothering me is that whenever i skip fever, nothing actually freezes. The board still visibly races through cascades at light speed.

That looked so broken even though it technically wasn't. It's skipping, after all.

So i finally checked why.

Turns out skipping only skipped some of the waits. Settlement still applied gravity and still pushed every step to the screen, just faster. And some delays respected the skip flag while others didn't, so it wasn't even consistently fast.

A more honest evaluation would be: half a fast-forward.

The fix needed two things that used to be one flag: resolving fast, and actually hiding the steps in between (animations). My initial solution only had one and that one was badly rushed too :)

Fastest solution, just cover up the board, hohoho :}

Hourglass, "Calculating final score..", done.

![The skip cover dimming the board](assets/journals/skip-fever-cover.png)

The cover dismisses itself when fever ends so it can't get stuck, and hands straight into the win flow.

While i was in there, i animated the three dots for extra polish.

---

## Journal 22 | Impasse | December 20th | ~15min

Hate to admit it but after finishing match-3 and the basic loop in cauldron, i no longer have a clear view of what lies ahead.

On the match-3 side there's the static mascot in the gamebar that needs to become alive with reactions to board state.

But i neither have the skills nor the full map in my head to commit to it, and the scope of it just looks so huge for me to comprehend.

I'll save that as game feel for later, ah.

On the cauldron side i literally have no inspiration. I initially planned on making an emoji-suika version, but introducing merge logic just opened so many branches. Like:

if 🔥️ + 💧️ = 🌬️, then 🌬️ + 🌬️ = 🥶️, then 🥶️ + 🔥️ = 🙂️
and maybe 💧️ + 💧️ = 🌊️, and then 🌊️ + 💣️ = 🧂️

The rank up is endless and i'm not even sure it's satisfying or if it actually makes sense.

Luckily it's not all hopeless.

I have a recent todo.

![Tapping the dots shows a global leaderboard coming soon banner](assets/journals/global-leaderboard-coming-soon.png)

Writing a server for leaderboard.

Yh.

Just gotta figure out how to do it.

## Journal 23 | One more ghost detail | December 21st | ~30 minutes

Before disappearing into server stuff, i did one last play test and as expected i noticed something.

💈️+ 👻️

The pole dropped by a ghost arrived without much warning. Technically fine, but it needed a moment where you could actually see what had landed before it went off.

Now, when it lands it makes an anticipation pulse before setting off. Then i spent some time playtesting and making sure the timing was right.

Then while i was there, i noticed that the daily claim notifications where too frequent, probably becuase of the small duration i set so that i could debug em faster.

Now that they work as intended, i turned them back to 24hrs.

![ghost+barberpole](./assets/journals/ghost+pole.png)

---

## Journal 24 | Choosing backend framework | December 21st | ~2 hours

Turns out "just write a backend" actually starts with deciding how much magic you want somebody else to write for you.

I spent some time weighing [Serverpod](https://serverpod.dev/), [Dart Frog](https://dart-frog.dev/) and [plain Shelf](https://plainshelf.org). Serverpod gives you batteries-included everything, which is cool, except i wanted to actually understand and join up the pieces myself instead of adopting a whole framework religion on day one.

Plain Shelf was another option but it meant i'd have to almost type an entire database app before i could even plug it into the game, which just destroys the purpose.

Dart Frog landed right in the sweet spot. It had the absolute minimum: routes, middleware... and most importantly, it was still the same pure Dart. Enough structure to move fast without hiding how everything works behind the scenes. Serverpod and plain shelf never stood a chance.

_How to do it?_

I kept the flutter game right where it lives and created `server/` beside it in the same repo, then added a shared pure-Dart `shared/` package to pass models between game and server.

![The server and shared folders beside the game](assets/journals/server-shared-layout.png)

Then to test the setup, i created a small endpoint.

`/health`

It just reports on the health of the server :}

Super glamorous, right ;)

---

## Journal 25 | Caddy file | December 22nd | ~2 hours

Getting the server running on localhost was easy. Getting a public url on Nest to return the exact same response was a whole different boss fight.

Nest gives you a remote server, except its internal ip isn't a public address i could just point my DNS to. Everything had to route through its hostname and dashboard proxy first. Now, i didn't know this, so i walked straight into an infinite redirect loop.

I put my subdomain (`api.grimoji.io`) in the container's Caddyfile, which felt logical at the time. What i didn't realize was that Nest's outer proxy already terminates HTTPS. So Caddy saw plain HTTP coming from Nest and redirected it to HTTPS, bounced it back out through Nest, which sent it back in as HTTP again...

But once it clicked, the fix was simple: make caddy listen on port 80 and reverse-proxy straight to port 8080 (where the server runs).

So Nest handles the public TLS cert, caddy just forwards the traffic like a cop, and dart frog serves the response.

I also wired up a `systemd service` so the backend stays alive after i close my SSH terminal.

Curling `https://grimoji.io` again and finally seeing `{"ok":true,"service":"grimoji","version":"0.0.4"}` come back felt so good.

To wrap up the session, i built a lightweight API client inside flutter and connected it to the live server. The debug console said it best.

![ApiClient logging server online](assets/journals/api-client-online.png)

---

## Journal 26 | Shipping a running executable | December 22nd | ~2 hours

I refuse to manually compile, ssh, scp, run sql migrations and restart the server every time i tweak a single route.

So i came up with the obvious solution: a ci workflow that watches the version string in `server/pubspec.yaml`. Whenever that version bumps, github-actions runs analyzer and tests, builds the release bundle, compiles a standalone executable, pushes it straight to the nest container, and restarts the `systemd` service.

All from a single version bump.

Sounds super clean when summarized in one sentence, but in reality, getting there meant wrestling broken shell snippets, mismatched remote paths, and shaky SSH connections that just decided to drop at the worst possible second.

I ended up littering the workflow with debug prints just to verify where files were actually landing on the container, then stripped them all once the pipeline was clear.

Then when i thought it was over, i got hit by a classic Linux "text file busy" lesson. Turns out, you can't overwrite an executable while the OS is actively running it (should've realized this cz it usually happens when i try to run a debug build while another window is open).

In this case, i was trying to swap the server binary with the new one but the server was running at the same time.

Instead of fighting it, i made the workflow upload the binary under a temporary filename and then atomically rename it into place on the server. So now the old process keeps running on its original `inode` until `systemd` cleanly restarts it onto the new binary.

While i was automating things, i made the /health endpoint read its version directly from server/pubspec.yaml too. Hardcoding a second version string in a route felt like a betrayal to automation, and it was one more thing i'd need to update every time the version changed.

Lastly, i scoped the server cliff notes to `server/` and `shared/` commits so server changelogs compare server tags instead of accidentally pulling in game release history.

Finally got a green end-to-end server release.

No leaderboard or guest signup yet, but at least shipping backend updates is now a single version bump instead of a manual ritual. This setup will make future updates way easier to ship.

---

## Journal 27 | A player without a signup form | December 22nd–23rd | ~2 hours

Nothing kills the game vibe faster than opening a game for the first time and immediately getting hit with an email and password wall. So in Grimoji, everyone starts as a guest.

Zero friction, straight to the board.

To make that work properly, i set up `PostgreSQL` on the server to actually hold the data, designed the `players` and `sessions` tables, built the shared auth DTOs, and wired up the connection pool, auth service and middleware.

The result was two routes `/auth/guest` + `/auth/refresh`.

How does it work?

`/auth/guest` takes a device id and hands back a fresh pair of tokens: a short-lived access token for requests and a longer-lived refresh token that keeps the same player around.

The short-lived access token is used to verify yourself when updating rank, score and so on.

If that token dies, i.e. it expires, `/auth/refresh` trades the refresh token for a new pair and kills the old one.

The refresh credential gets hashed before it ever touches the database, so a leaked table doesn't hand out working sessions. And that stable identity is what profiles, stats and future account linking will attach to later.

One thing remains: testing the flow against the deployed database.

---

## Journal 28 | Features of what, exactly | December 23rd | ~1 hour

Took a break from networking to deal with the folder structure that had stopped making sense.

`features/` had quietly become the catch-all answer to every architectural question.

Audio? Feature.

Player profile? Feature.

The entire core match board?

Also a feature.

When everything is a "feature," nothing actually tells you where it belongs.

So I reorganized the client layout: moved the core gameplay pieces under `game/`, grouped the actual mechanics together, pulled the map and profile under their real owners, and placed level models, chapters, and screens where they logically live.

I also renamed the core match mechanics directory to `match3` so the folder name actually describes the game instead of sounding like generic boilerplate.

Mostly moving files and fixing broken imports rather than inventing new gameplay, sure—but doing this cleanup before server-backed state and network sync start touching everything saves a massive headache down the road.

---

## Journal 29 | The env file | December 23rd | ~30 minutes

The game already had its env vars handled, which made it easy to forget the dart frog server needed its own.

So i forgot, and the errors yelled it in my face a few times till i figured it out.

I didn't include the `.env` for the servere.

So i wrote a lightweight config loader and wired it into server startup. Real environment variables win over a local `.env` file, and a missing required variable fails fast instead of letting the backend boot silently with an empty database URL or blank JWT secret.

Then i documented how to setup in the [Readme](./server/README.md) while it was still fresh in my head. The next time i forget which process loads which file, i'd rather read my own notes than debug missing env vars over SSH at 2 AM.

