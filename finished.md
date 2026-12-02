# Finished

Handoff log for the next agent. Read this file and `plan.md` (shared rules and the provider contract) and you can continue without reading anything else. Newest work goes at the bottom of each section. Append, do not rewrite.

## State on 2026-12-01

| Piece | Where | State |
| --- | --- | --- |
| Peso Collector (array) | `array/` | done, v0.6.0, contract v2 queue provider and places provider inside |
| Peso Graph | `graph/` | done, merged to develop, CI green |
| Peso Stack | `stack/` | built, ready for phone test with v0.6.0 |
| Peso Queue | `queue/` | finished in code on branch `queue`, build and phone test not verified |

Nothing was run on a phone. The owner debugs on device.

## Peso Queue: what was finished

- removed the in-memory fake client and its test. The app uses `ProviderArrayClient` only (`queue/lib/core/data/provider_array_client.dart`). It has a transport seam, so tests give it canned JSON.
- `AppState` (`core/state/app_state.dart`): gate status (loading, not installed, not ready, update needed, signed out, signed in), session token in shared_preferences, theme, tab index, `refresh_tick` to reload lists, `run(call)` that signs out on `unauthorized`.
- screens: gate, login, signup (copied from stack, renamed), Market, Item, Lines, Selling, Profile, bottom navigation shell with four tabs.
- queue data structure: `LineQueue<T>` (linked FIFO) and `LineView` (position, people ahead, people behind), drawn by `LineDots` and `LinePanel`.
- Market: search (submit), All, Bills, Coins pills (client side on `slot_index`, fetches 100). Item rows show the line length.
- Item: front and back photo through the `read_photo` channel, details, line panel, Join Line, Leave Line, Open App (on turn or availed).
- Lines: each line with status, people ahead or time left on a turn, Open App button on turn or availed.
- Selling: seller view of who is lined up on own items. Uses the new provider method `owner_lines`.
- provider: `array/android_overlay/QueueProvider.kt` got `owner_lines` (additive, `ping` still returns 1). Documented in the contract table of `plan.md`.
- CI: `.github/workflows/queue_build_apk.yml` builds `PesoQueue-apk` on push to develop, main and queue.
- docs: `queue/README.md`, root `README.md` (Sister Apps), `INSTALLATION.md` (sister apps), `plan.md` Track B all done plus log lines.
- tests: `queue/test/provider_array_client_test.dart`, `line_labels_test.dart`, `line_queue_test.dart`, `models_test.dart`.

## Known gaps and next steps

1. Run the CI build for `queue`. No compiler was available here, so compile errors are possible. Fix red before anything else.
2. Array side of `owner_lines`: `array/README.md` and `array/pubspec.yaml` were not bumped. Track A should note the method and bump the version when it merges `array_v2` (A8). If A8 edits `QueueProvider.kt`, expect a small merge overlap near `dispatch` and the end of the file.
3. Peso Stack still needs A8 (`list_collectors`, `get_collection`, `get_slot`, `total` and `owner_id` on `list_items`, `status` and `cell_index` on `Item`, photos for collected items, `ping` 2, `get_item` for collected items). Until then it shows the update screen.
4. Phone checkpoint (root `plan.md`, Integration checkpoints): sign up in Peso Queue, sign in to Peso Collector with the same account, join a line, check Your Turn, open Peso Collector and avail, second account joins and cannot avail, cancel moves the line, leave moves the line up, a turn expires after 24 hours.
5. Peso Queue needs a Peso Collector build with the queue provider. A Peso Collector without `owner_lines` makes the Selling tab show the error state only. The other tabs still work.
6. Market fetches up to 100 items and filters Bills and Coins on the phone. If the list grows, add paging with `offset` in `MarketScreen`.
7. The Lines tab reloads on pull to refresh and when the app resumes. There is no push update. The turn timer text refreshes every 30 seconds.

## Rules to keep

- commits: author ryzkeos <johnruenz777@gmail.com>, lowercase messages, one logical change each, no mention of tools or assistants. Never merge a pull request yourself.
- pull requests are opened with `gh api repos/ryzkeos/opiala-roque/pulls -f ...` because `gh pr create` returns 403.
- no fake client and no mock data in any sister app. Mock data lives in array, in the database.
- code style: snake_case files, folders and variables, PascalCase classes, no code comments.
- frontend rules: sizes come from the parent, rows spread across the full width, nothing wraps, labels are title case, a button shows only its icon when its cell is under 104 wide (`FitRow` and `FitButton`).
- CI is the only compiler (no Flutter or pub.dev in the sandbox).

## Log

- 2026-12-01 queue app finished in code (B0 to B9), fake client removed, `owner_lines` added to the provider, docs and handoff written
- 2026-12-01 array upgraded to v0.6.0 (A8): Contract v2 implemented in `QueueProvider.kt` for Peso Stack, collection counts test added, `array/README.md` and `plan.md` updated for all four systems
