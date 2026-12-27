# SprintTriage

**Six people want dark mode. Two can’t finish setup. What gets the next three days?**

I built this iPhone app to make a sprint decision easy to question. The reviewer can inspect the English and Arabic reports, correct a grouping, change capacity and see why the plan changes. Only the reviewer can save a local ticket.

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="https://raw.githubusercontent.com/MahranBayed/SprintTriage/main/Docs/Poster.png">
    <img src="Docs/Walkthrough.gif" width="640" alt="SprintTriage prioritizes two VoiceOver reports over six dark mode requests, reduces the plan from three days to one and pauses when evidence is missing.">
  </picture>
</p>

The animation illustrates the fictional planning exercise. [Product decision](Docs/Product-decision.md) · [Agent and tools](Sources/TriageCore/Planner.swift) · [Approval checks](Sources/TriageCore/Approval.swift) · [Evaluation results](Docs/Evaluation.md)

## Try it in a minute

Open **SprintTriage.xcodeproj** with Xcode 26 or later. Choose the **SprintTriage** scheme and an iPhone simulator running iOS 17 or later. Run the app. There are no API keys, external packages or accounts to set up for the simulator demo.

| Try this | What to look for |
| --- | --- |
| Start with three days and sample test Q01 | The app links F07 and F08 to a VoiceOver issue. It proposes two days to fix focus and one day to verify both languages. |
| Switch to one day | Keep the blocker first. Reproduce the problem and write a failing test. Defer the full fix. |
| Turn Q01 off | The plan requests evidence. Ticket approval is disabled. |
| Open Feedback | Inspect each original report. Reassign a topic and see how the plan changes. |
| Tap العربية | The layout mirrors. The reports and capacity stay the same. |
| Restore Q01 and review | Approve the local ticket, inspect the saved steps and undo it to free the sprint slot. |

### On an iPhone simulator

<p align="center">
  <img src="Docs/Plan.png" width="265" alt="English planning screen with a three-day VoiceOver fix and both cited feedback reports.">
  <img src="Docs/Arabic.png" width="265" alt="Arabic right-to-left screen requesting missing evidence after capacity drops to one day.">
</p>

## How the agent works

- **Local rules** use a bilingual vocabulary and an explicit priority policy. This is the default on every device. It runs without a model or network connection.
- **On-device AI** is optional on compatible iOS 26 or later devices with Apple Intelligence enabled and the system model available. The model assigns related reports to one of three topics, chooses between available read tools and proposes an action. Swift handles mandatory steps, applies reviewer corrections and checks each result. [Model adapter](Sources/TriageCore/DeviceModel.swift)
- **Decision steps** show the reads actually used and the source IDs. If evidence is missing for a blocker, the plan can stop before checking capacity or existing work. A failed model request leaves an explicitly labeled local plan.
- **Approval** compares the reviewed input with the current inbox. It checks effort, evidence and citations again. An identical retry returns the original receipt. A second different ticket cannot replace the first one. The board uses SwiftData and never connects to an issue tracker.

This is a constrained product demo. Q01 represents one fictional QA observation for the Continue button. It cannot verify arbitrary feedback. The planner does not infer a population impact from eight reports.

## Share a fictional sample

Select a short piece of plain text, such as “VoiceOver skips Continue during setup.” Open the iOS share sheet and choose **Add to SprintTriage**. Check the preview, confirm and reopen the app. The Feedback screen lets you remove a shared sample.

The extension accepts up to four additional excerpts of up to 240 characters and 1,024 UTF-8 bytes each. The host and extension use an App Group to exchange local samples. For a signed device build, select your development team and configure a group you own for both targets. Keep the identifiers in the [entitlements](Shared/SprintTriage.entitlements) and [bridge](Shared/InboxBridge.swift) consistent. The bundled scenario also works without imports.

Use made-up reports only. The app has no analytics SDK or network client. Local storage may be included in device backups. This repository includes only fictional feedback.

## Why local rules are the default

On the [24 fictional cases](Docs/Evaluation.md), ranking by request count matched 17 expected decisions. The offline planner matched 19 on its first run and all 24 after I corrected how it handles positive feedback. These are regression results on the same examples.

The optional model matched 20 decisions in a separate Mac run. Swift rejected two proposals, and the model misread two reports about successful navigation. A valid report ID alone can’t tell you whether a user is blocked. That’s why the review screen keeps the original evidence within reach and the agent cannot save a ticket.

## Reproduce the checks

```sh
swift test
swift run -c release triage-eval
swift run -c release triage-eval --json
```

Run **Product → Test** in Xcode for the [iPhone UI tests](UITests/SprintTriageUITests.swift). For optional live checks on a supported Mac, use `TRIAGE_LIVE_SMOKE=1 swift test --filter PlannerTests` or `swift run -c release triage-eval --live`. The [24-case evaluation](Docs/Evaluation.md) separates the frequency baseline, offline rules and live model. Simulator tests exercise local decisions.
