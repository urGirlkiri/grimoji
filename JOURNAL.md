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
