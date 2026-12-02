# steps_plan

goal: every array purchase lands in the seller's queue, buyers can attach a message and offer, sellers get a proper card with approve, reject and send message.
rule: one step per commit on develop, commit message starts with the step id (s1:, s2:), tick the box in the same commit. next agent: run `git log --oneline -12`, find the last ticked step, continue with the next one. CI is the only compiler, check the run after each push.

- [x] s1 array: availing in peso collector creates the queue entry (blocked buyer joins the line, direct avail writes an availed entry). files: array/lib/core/data/line_repository.dart, chat_repository.dart
- [x] s2 array: line_entries gets `message` and `offer` columns, database version 6 with a safe migration. file: array/lib/core/db/app_database.dart
- [x] s3 provider: `join_line` takes optional `message` and `offer`, `owner_lines` returns them, new `send_message` method, `ping` returns 4. file: array/android_overlay/QueueProvider.kt
- [x] s4 queue client and models: `OwnerEntry` gets message and offer, `join_line` and `send_message` calls. files: queue/lib/core/data/*
- [x] s5 queue buyer: join sheet with message and offer (sale items). files: queue/lib/features/item/*
- [x] s6 queue seller: redesigned card (photo, price, buyer, message, offer) with Approve, Reject, Send Message. file: queue/lib/features/selling/selling_screen.dart
- [x] s7 docs: plan.md contract v3 rows, versions and readmes for array and queue, tick everything
- [x] s8 queue selling: items list with Serve Queue, per-item queue page, buyer details modal (approve, reject, message). files: queue/lib/features/selling/*
