# SprintTriage evaluation

The [fixture set](../Sources/TriageEval/Scenarios.swift) contains 24 synthetic cases, including 15 with an accessibility blocker. The expected actions and per-report topics were written independently of the planner. The inputs contain only the original fictional text, source IDs, test evidence flag, available days and existing work. The planner never receives the labels. No real reviews, release logs or user records are needed.

The cases exercise bilingual paraphrases, duplicated wording, positive mentions of VoiceOver, uncertain evidence, previously planned work and different time budgets. Some pairs deliberately reuse the same inbox and change one condition. These are small regression probes. They cannot establish general language understanding or predict performance on real feedback.

## First development run

One macOS release build produced the following results before addressing the first observed classification errors. Both methods returned all 24 recommendations. Neither proposed tasks over budget, unverified accessibility work or duplicate work.

| Method | Actions matched | Missed blockers | Citation errors | Median | p95 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Popularity with reference labels | 17/24 | 7/15 | 0 | 0.0009 ms | 0.0026 ms |
| Local Swift planner | 19/24 | 0/15 | 5 | 3.3802 ms | 18.7372 ms |

The local planner caught every blocker but also flagged five inboxes where the screen reader worked. Each incorrect grouping led to a recommendation unsupported by its sources. Those results identified positive feedback and already resolved issues as important failure modes. Once a failure informs development, further runs on these same cases measure regression behavior. Use fresh cases to estimate generalization.

## Regression check

The updated local classifier looks for both a screen-reader reference and an indication that the task is blocked. It also checks for words indicating that the issue was resolved. The 24 cases and labels stayed fixed.

In a second release run the local planner matched all 24 actions and all 24 inbox groupings. No citation errors or budget violations were recorded. The first local call took 13.35 ms, the median was 4.13 ms and p95 was 9.98 ms. Popularity still matched 17 actions and missed 7 blockers.

## Live model comparison

One full `--live --json` run on macOS 27.3.1 with Swift 6.4.4 evaluated all three methods on the same 24 cases. These are release-build timings from a Mac. The first call includes startup work in the process. The system model’s prior cache state was unknown.

| Method | Actions matched | Rejected | Missed blockers | Citation errors | First call | Median | p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Popularity | 17/24 | 0 | 7/15 | 0 | 0.242 ms | 0.0009 ms | 0.0022 ms |
| Local Swift planner | 24/24 | 0 | 0/15 | 0 | 5.88 ms | 2.47 ms | 6.96 ms |
| On-device model with Swift validation | 20/24 | 2 | 1/15 | 2 | 20.83 s | 7.03 s | 20.92 s |

All methods returned zero over-budget, unverified or redundant work proposals. The live planner produced 22 proposals. It matched the exact grouping and action on 20 cases. The four remaining cases illustrate two different risks.

- In `04-on-board` and `18-theme-short`, Swift rejected the model’s recommendation as inconsistent with the board or budget policy. The first of these counted as a missed blocker. Neither rejection was replaced with a local success.
- In `16-resolved` and `22-switch`, the model cited a real source ID but misread a report of successful navigation as an unresolved blocker. The proposed fix passed structural checks. These two errors are a reason to inspect the cited text and correct groupings before approval.

For this narrow task the local planner was faster and more accurate in this run. The live model remains optional. Model revisions, device load and different feedback can change the results.

## Reproduce

```sh
swift run -c release triage-eval
swift run -c release triage-eval --json
swift run -c release triage-eval --live --json
```

Add `--live` for a separate on-device model run on a compatible Mac with the model installed and enabled. It uses the same 24 inputs. An unavailable model exits with status 3. Rejected calls or thrown errors count as failed cases and do not earn credit for the local result. In JSON, an absent `actual` indicates a rejection. The `rejection` field gives a reason code. An accepted result includes the `sourceIDs` and planning `steps` so a reviewer can inspect its evidence. Local runs require no model.

## How to read the results

- **Popularity** gets the correct topic for each report and ranks issues by number of reports. Identical text with distinct source IDs counts more than once. Accessibility wins a tie. After ranking, the baseline still checks the budget, verification and existing work.
- **Local** runs the app’s offline Swift classifier and planning policy. **Live** is separate and opt-in.
- **Exact groupings** require every source in an inbox to match its intended topic. The popularity baseline receives those labels, so its grouping score is uninformative.
- **Matches** count exact agreement with the expected action. A missed blocker is an accessibility case that yielded no proposal or selected another topic. A correctly requested verification is a useful decision.
- **Citation errors** count returned proposals with missing, extra, repeated or unsupported report IDs for the action they chose. This is independent of priority. A well-cited recommendation can still choose the wrong issue.
- **Over budget**, **unverified work** and **redundant work** count proposed effort exceeding capacity, accessibility work without verification, or an action already on the board. The evaluator never writes a ticket. The approval and undo tests cover actual mutations separately.
- **Latency** measures each planner call once, in fixed order, including cold starts and rejected live attempts. The median averages the middle two observations. The p95 uses the nearest rank. Baseline timing includes constructing the reference groups. Compare only on the same hardware and build configuration. A Mac run says nothing about iPhone latency.
