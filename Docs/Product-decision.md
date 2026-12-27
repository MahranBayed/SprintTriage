# What earns the next sprint?

**Decision.** Prioritize restoring access to onboarding over adding dark mode. The goal is to let a person using VoiceOver complete setup in both supported languages.

## Evidence and uncertainty

The fictional journal has six requests for dark mode, F01 through F06. F07 and F08 describe the same blocked action in English and Arabic. We keep both identifiers under one issue. Two reports do not establish two distinct affected users or a failure rate.

In this exercise, QA observation Q01 confirms that VoiceOver skips Continue. The reports establish a symptom. They do not explain whether focus order, labeling or view state caused it. Without Q01, request a reproduction and leave the board unchanged.

## Capacity and ownership

| Capacity | iOS owner | QA owner | Deferred |
| --- | --- | --- | --- |
| Three days | Isolate the focus problem and fix navigation in two days | Spend one day verifying English and Arabic paths with VoiceOver | Dark mode |
| One day | Prepare repeatable steps and a failing test | Review the expected focus order before the next sprint | Full fix and dark mode |
| Missing evidence | Keep both source reports linked | Collect steps and expected versus actual behavior | Ticket approval |

A count-based policy would choose the theme. Here we prefer restoring a blocked core task. If a reviewer shows the reports belong to another issue, correct their groups before spending time. Treat the one-day investigation as a separate deliverable.

## Acceptance and follow-up

1. Start a fresh session and navigate with VoiceOver. Focus lands on Continue, reads its label and allows activation. Repeat in Arabic with right-to-left layout.
2. Record successful completions divided by attempts separately for each language. Proposed gate for the fictional journal is five out of five scripted attempts per language. Verify that larger text and touch navigation still work.
3. If either language cannot complete setup, hold the change, reopen the issue and retain the previous behavior for investigation. If both pass, review dark mode for the next sprint.

These are proposed checks for the fictional product. They are separate from the automated tests of SprintTriage itself. The app does not ship the journal, modify a production board or collect usage metrics.

## What I would measure before expanding the agent

A convincing recommendation links to the right reports, respects estimates and responds to contradictory evidence. Compare against ranking by request count. Count missed blockers, citation errors, budget violations and rejected model calls. Measure response time on the target device before making a latency claim. Test the approval boundary separately with stale inputs, retries and undo.
