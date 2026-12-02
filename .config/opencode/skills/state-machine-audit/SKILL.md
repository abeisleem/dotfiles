---
name: state-machine-audit
description: State machine audit of a codebase. Finds implicit state machines, writes each one out explicitly, models the risky ones in TLA+, model-checks them, and reports unhandled states and bugs. Use when the user asks to find implicit state machines, audit state handling, or write and check TLA+ models of existing code.
---

# State machine audit

Report-only: change none of the target code. Write specs and checker output to a fresh scratch directory (`mktemp -d`). The deliverable is the report in step 6, in chat.

Model the code **as written**, not as intended. The bugs are in the gap between the two.

Cite `file:line` only from a file you opened, never from truncated search output.

## Orchestration

For a small target, with two or fewer machines worth modelling, run every step yourself. Otherwise you orchestrate, and subagents do the legwork in two waves. When the user names models for the workers, pass them on every dispatch.

1. Steps 2–3: one subagent per area (service, package, or top-level directory). Each returns its machines written out as in step 3. Merge them; a field written from two areas is one machine.
2. You rank the merged machines. Then run steps 4–5 with one subagent per machine within the cap. Each gets that machine's write-up and returns its spec path, the checker result, and its counterexamples, classified.

Keep these for yourself:
- interactions between machines (two machines writing the same record);
- verification. Before a finding enters the report, re-open the code for every step of its trace. For each passing spec, check that every write site has an action whose comment points at real code. A missing action is a false pass.

## 1. Scope

Take the path the user gives you; with none, use the repo root. Identify where state is stored (ORM models, schemas, migrations, caches), every actor that writes it (HTTP handlers, jobs, consumers, webhooks, CLI), and how they run concurrently (workers, instances, retries).

## 2. Hunt implicit state machines

A state machine is **explicit** when the code has one declared set of states *and* one place that decides which transitions are legal. Any other state that moves through a lifecycle is **implicit**, including an enum that many files assign inline.

Signals:
- `status` / `state` / `phase` / `stage` / `step` fields, string or enum.
- Boolean flag clusters whose combinations encode a state (`is_paid`, `is_shipped`, `cancelled`).
- Nullable timestamps used as state (`confirmed_at`, `processed_at`).
- Branches on a status, especially with a missing case or a catch-all `else`.
- Retry counters, leases, locks, heartbeats, "pending" rows a sweeper picks up.
- Webhooks and queue consumers that change a record a request path also changes.
- Multi-step flows spread across jobs or services (checkout, onboarding, provisioning, sync).
- UI state built from separate `loading` / `error` / `data` flags.

For each candidate, list every write site and count the distinct files that write it. Done when every write site of every candidate is listed.

## 3. Write each machine out

For each machine:
- **States**: every value the stored state can actually hold, including flag combinations the code never names, and null.
- **Transitions**: from → to, trigger, guard, `file:line` of the write.
- **Atomicity**: what makes each write safe against a concurrent writer. Search for the guard as well as the write: row locks (`FOR UPDATE`), version or etag checks, conditional updates (`WHERE status = ...`), unique constraints, idempotency keys. A concurrent writer with none of these is a read-modify-write race.
- **Exits**: terminal states, and whether every non-terminal state has a way out (timeout, retry, operator action).

Render each one as a transition table plus a Mermaid `stateDiagram-v2`. Rank the machines by blast radius (money, data loss, security, users stuck) times exposure (writer count, concurrent actors). Done when every candidate is written out or dismissed with a one-line reason.

## 4. Model in TLA+

Model the five highest-ranked machines, or as many as the user asks for; the report lists the rest as not modelled. Write each as `<Name>.tla` + `<Name>.cfg`:
- One variable per piece of stored state; separate variables for in-flight messages, jobs, and retries.
- One action per indivisible step of the code. An unguarded read-modify-write is two actions, so the checker can interleave other actors between them. Above each action, write a comment naming the function and `file:line` it models.
- The failures the code is exposed to are actions too: crash between two writes, duplicate delivery, out-of-order callback, timeout firing after success.
- `TypeOK`; safety invariants stating what must never happen; liveness under weak fairness (every non-terminal state eventually ends).
- Small constants: 2 actors, 2 records, a retry bound of 2.

## 5. Check

From the scratch directory, run `<skill dir>/scripts/check.sh -deadlock <Name>.tla`. It runs everystate, a TLC-compatible checker that the script keeps current inside this skill. `-deadlock` turns off deadlock reports, because terminal states legitimately stop; the liveness properties catch stuck states.

When the spec is wrong about the code, fix the spec. Keep every property at full strength; a property weakened to pass hides the bug it was written to find.

Prove each passing property can fail: break the guard or drop the fairness it depends on, confirm the checker goes red, then restore it. A property that cannot go red is vacuous; rewrite it.

For each counterexample:
1. Map every step of the trace to code through the action comments.
2. Confirm the path is reachable in the code, not just in the model.
3. Classify it: **bug** (reachable and wrong), **unspecified** (reachable, and nobody has decided what should happen), or **model artifact** (dismissed, with the reason).

Done when every property passes with a red-check behind it, or has each of its counterexamples classified.

## 6. Report

1. **Summary**: machines found, machines modelled, findings by class.
2. **Findings**, most severe first: the trace retold in the code's own terms with `file:line`, why it matters, and the smallest fix. Suggest fixes; don't apply them.
3. **Machines**: per machine, the table, the diagram, its rank, and modelled or not.
4. **Make it explicit**: for the top machines, where the single transition definition should live (enum + transition function, state-machine library, DB constraint), and which write sites move behind it.
5. **Artifacts**: the scratch directory, the everystate version, and each spec with its checker result.
