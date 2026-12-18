# DAYLO Phase 1: product refinement

## Product
DAYLO helps users make time for real-life experiences rather than passively scroll. The main loop is: discover a manageable activity, choose a quest, do it, save a memory, reflect. The measurable in-app outcome is completed quests per week, not time spent in the app. DAYLO does not measure actual device screen time or verify time offline.

## Implementation
- Welcome copy retains Stop scrolling. Go strolling.
- Onboarding adds an optional-to-adjust offline plan: focus, barrier and weekly goal (1, 3 or 5).
- The Plot prioritizes today's DayDrop and a weekly progress card with a Monday–Sunday boundary. Footprint comes before levels and the three existing achievements. Direct shortcuts scroll to DayDrop and SharedLore.
- Preferences are UID-scoped SharedPreferences on each device, deliberately not Firestore fields until deployed rules are reviewed. They can be changed in The Plot. Goal counts and recaps come from existing synced quest data. Account deletion clears these local preferences.
- Outside preserves the Places/Adventures layout, adds time filters using the upper bound of published activity duration estimates, prioritizes interests and plan focus, and supplies three free 10–15 minute ideas. Time estimates exclude travel. Existing Places pagination increases from 120 to 200 maximum on demand, with no extra automatic requests. Actual results depend on Geoapify coverage, area, API key and quota.
- Weekly Recap uses existing query patterns for the selected calendar week. Shows completed quests, points, shared quests, distinct catalog activity IDs, saved places and memories; sharing is explicit text sharing.
- Typography is more compact, with 24/22/18 headline sizes, 14/13/12 body sizes and preserved 48px primary button targets. Sora and Plus Jakarta Sans remain, with Monochrome, stronger Cherry and After Hours red/blue accents.
- Existing Firebase/Supabase photo sync remains intact. No new paid service, dependencies or required Firestore schema change.

## Verification checklist
1. Run flutter pub get, flutter analyze, flutter test.
2. Test new onboarding, existing accounts' edit goal, and goal completion across Monday and Sunday.
3. Try time caps 15/30/60 minutes and all day; check group and budget filters still apply; verify quick activities can become quests.
4. Test DayDrop and SharedLore shortcuts, including after scrolling down the Quests page.
5. Open Weekly Recap from Plot and LoreVault; navigate between weeks, compare totals with real test completions, share text, open memories.
6. Inspect three themes at common phone sizes and with larger OS text scaling enabled.
7. Test Geoapify with the existing API key and check place results and quota.
8. Verify photo upload from the previous Supabase change in a separate end-to-end test.

The Flutter SDK is not installed in the editing environment. Automated Flutter tests are added but still need to be run on a Flutter machine.
