---
name: orchestrate-claude
description: "Fan a large job out to Claude subagents when it splits into independent pieces, with each piece on the cheapest model suited to it. Anything else runs directly in the session."
disable-model-invocation: true
---

# Orchestrate Claude

One strong model working alone is the baseline. Delegation buys parallel time, and it saves money only on bulk work; it does not buy a better answer. So **fan out** when the job earns it, and otherwise do the job yourself.

## 1. Gate

Fan out when both hold:

- **Independent**: the job splits into pieces that need nothing from each other's results and edit disjoint files.
- **Bulk**: the pieces together exceed what one session can comfortably read, or there are enough of them that running in parallel saves the user real waiting time.

A chain of dependent steps, a change to coupled code, or a job that one session would finish about as fast fails the gate. Then say so in one line and do the job directly, start to finish; the rest of this skill does not apply.

The exception is a task whose own words ask for a fan-out or parallel workers; invoking this skill is not such a request. Then fan out the independent pieces even when they are not bulk, and mention it if working directly would be faster.

When only part of the job passes, fan out that part and keep the rest. Settle shared decisions (interfaces, naming, the approach) yourself before dispatch, so that no two workers decide them differently.

## 2. Split and route

Cut by context, not by role: one worker owns a piece from reading to checking. Splitting one piece into planner, coder, and tester makes each of them rebuild the same context.

Spawn general-purpose subagents. Route each piece to the first row that fits, and set its `model` and `effort` explicitly:

| Piece                                                                                             | Model    | Effort                                  |
| ------------------------------------------------------------------------------------------------- | -------- | --------------------------------------- |
| A label or field pulled from supplied input: classify, extract, yes/no                            | `haiku`  | `low`; `medium` when it must open files |
| Fully specified by the brief, and a command can prove it right (test, typecheck, schema, compare) | `sonnet` | `medium`                                |
| Bulk reading whose findings cite evidence you can open: audits, defect searches, surveys          | `sonnet` | `high`                                  |
| Everything else: design, hard debugging, or a judgement nothing can check                         | `opus`   | `medium`                                |

- Batch `haiku` items that share a label set into one brief, and keep each worker's context under 100k tokens, where its price jumps fivefold.
- When a piece needs most of this conversation to make sense, use a fork (`subagent_type: "fork"`) instead of a long brief. It shares your prompt cache and runs on your model, so the table does not apply to it.
- If the harness cannot set a model or effort, let workers inherit the session's and tell the user.

This step is done when every piece has a row or a fork, and the user has seen the split in a few lines (pieces, model for each). Go on without waiting for approval.

## 3. Dispatch

Send all pieces in one message so that they run in parallel. Past about ten pieces, or when every piece goes through the same stages, use the Workflow tool if the harness has it, with the same models and efforts: results then stay in the script instead of filling your context.

General-purpose workers load the project's instruction files but see none of this conversation. Each brief carries:

- the objective, and the decisions already settled that bear on it;
- where to look, and what to leave alone;
- the check to run, scoped to that piece, or the evidence to cite (`path:line`) when there is no check;
- the return format: a short result, not a transcript;
- "If the brief leaves a decision open, return the question instead of guessing."

When a worker returns a question, answer it by messaging that same worker, or re-spawn on the same model with the answer in the brief if the harness cannot resume one; ask the user only when the decision is theirs. This step is done when every piece has returned a result.

## 4. Check and escalate

Run the project's checks over the combined result yourself, with output trimmed to the failures. For pieces with no check, open the cited evidence for the claims that the final answer rests on.

Give a failed piece one retry with the failure output in the brief: `haiku` pieces go to `sonnet` `medium`, `sonnet` pieces to `opus` `medium`, and `opus` pieces to `opus` `high`. If the retry or a fork fails, take the piece over yourself.

Done when every piece has passed its check, had its evidence confirmed, or is reported as blocked with what would unblock it. Reply with the combined result, then any piece that was escalated or blocked.
