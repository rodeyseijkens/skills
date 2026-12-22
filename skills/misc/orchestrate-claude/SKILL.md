---
name: orchestrate-claude
description: "Fan a large job out to Claude subagents when it splits into independent pieces, with each piece on the cheapest model that passes its check. Anything else runs directly in the session."
disable-model-invocation: true
---

# Orchestrate Claude

One strong model working alone is the baseline. Delegation buys parallel time, and it saves money only on bulk work; it does not buy a better answer. So **fan out** when the job earns it, and otherwise do the job yourself.

## 1. Gate

Fan out when both hold:

- **Independent**: the job splits into pieces that need nothing from each other's results and edit disjoint files.
- **Bulk**: the pieces together exceed what one session can comfortably read, or there are enough of them that running in parallel saves the user real waiting time.

A chain of dependent steps, a change to coupled code, or a job that fits in one session fails the gate. Then say so in one line and do the job directly, start to finish; the rest of this skill does not apply.

When only part of the job passes, fan out that part and keep the rest. Settle shared decisions (interfaces, naming, the approach) yourself before dispatch, so that no two workers decide them differently.

## 2. Split and route

Cut by context, not by role: one worker owns a piece from reading to checking. Splitting one piece into planner, coder, and tester makes each of them rebuild the same context.

Route each piece to the first row that fits, and set `model` and `effort` explicitly on every spawn:

| Piece                                                                                             | Model    | Effort                                  |
| ------------------------------------------------------------------------------------------------- | -------- | --------------------------------------- |
| A label or field pulled from supplied input: classify, extract, yes/no                            | `haiku`  | `low`; `medium` when it must open files |
| Fully specified by the brief, and a command can prove it right (test, typecheck, schema, compare) | `sonnet` | `medium`                                |
| Everything else: judgement, review, debugging, or output nothing can check                        | `opus`   | `medium`                                |

- Batch `haiku` items that share a label set into one brief, and keep each worker's context under 100k tokens, where its price jumps fivefold.
- When a piece needs most of this conversation to make sense, use a fork (`subagent_type: "fork"`) instead of a long brief: it shares your prompt cache and runs on your model.
- If the harness cannot set a model or effort, let workers inherit the session's and tell the user.

Tell the user the split in a few lines (pieces, model for each), then go on without waiting for approval.

## 3. Dispatch

Send all pieces in one message so that they run in parallel. Past about ten pieces, or when every piece goes through the same stages, use the Workflow tool if the harness has it, with the same models and efforts: results then stay in the script instead of filling your context.

Workers load the project's instruction files but see none of this conversation. Each brief carries:

- the objective, and the decisions already settled that bear on it;
- where to look, and what to leave alone;
- the check to run, or the evidence to cite (`path:line`) when there is no check;
- the return format: a short result, not a transcript;
- "If the brief leaves a decision open, return the question instead of guessing."

## 4. Check and escalate

Run the project's checks over the combined result yourself, with output trimmed to the failures. For pieces with no check, open the cited evidence for the claims that the final answer rests on.

Re-run a failed piece once, one step up, with the failure output in the brief: `haiku` → `sonnet` `medium` → `opus` `medium` → `opus` `high`. If it fails again, take it over yourself.

Done when every piece has passed its check or is reported as blocked with what would unblock it. Reply with the combined result, then any piece that was escalated or blocked.
