---
description: Understand a PR's architecture and changes through a guided review
model: openai/gpt-6.1-sol
subagent: false
---

Review PR $ARGUMENTS in the current repository (usage: `/pr 1522`), using the workflow for its PR type.

## Scope

- Assume `gh` and `gh api` are available and authenticated; skip preflight checks. Validate the PR number, resolve the repository, and fetch metadata, commits, discussion, diff, and relevant base/head code. Record the reviewed base/head SHAs. Ask only about actual blockers or ambiguity.
- Preserve local work; do not switch branches, edit implementation code, or publish anything to GitHub unless separately requested.
- Throughout this workflow, exclude all tests and test-only fixtures, snapshots, helpers, and configuration, plus whitespace-only edits. Retain shared production code and behavior-affecting whitespace. In mixed files, exclude only the relevant portions. “Complete coverage” below means everything remaining, including configuration, dependencies, documentation, generated artifacts, and deletions.
- Classify using distinct OTHER PRs incorporated into this PR's changes: **integration** if more than one, **feature** if zero or one. Verify through history and metadata, including squash/rebase evidence; exclude base history, base-sync merges, mere references, and duplicates. Ask if uncertain.

## Integration PR

Review for correctness, edge cases, and interplay between constituent PRs, especially API contracts, call sites, data flow, ordering, and conflicting assumptions. Report actionable findings by importance with locations, evidence, and impact. Separate confirmed bugs from questions; state when none are found and note verification limits. No preparation files or gated walkthrough are required.

## Feature PR: prepare before explaining

Focus on understanding architecture and moving parts; leave line-by-line review to GitHub.

Create a unique directory under `/tmp/opencode/` named with the repository and PR number. Read the in-scope diff without truncation and enough old/surrounding code and callers to explain it. Produce these files in sequence:

1. **`components.md`:** Inventory coherent semantic changes. A component may be a function, loop, constant, or a larger related implementation; these are possible boundaries, not reasons to split. Keep code serving one responsibility together, especially new code: do not make every helper, branch, constant, or call site a separate component. Split only when a part has an independently meaningful purpose, design decision, or requested-change discussion. Give each a plain-language name, role, old/new locations, and relationships. Map every in-scope file/hunk to its components; group mechanical/generated edits only with an explanation.
2. **Update `components.md`:** Classify each component as **NEW**, **DELETED**, **CHANGED**, **MOVED**, or **CHANGED+MOVED**. Match old/new implementations semantically rather than treating relocations as unrelated additions and deletions.
3. **`justifications.md`:** Reference those components and explain:
   - **Deleted:** why removed, what replaces or eliminates its responsibility, and whether a gap remains.
   - **Moved/changed:** why moved and from/to where; why changed; old versus new behavior, responsibilities, and contracts, as applicable.
   - **New:** why needed and why existing code cannot be reused. Inspect plausible alternatives and acknowledge viable reuse rather than inventing a justification.
4. **Update `justifications.md`:** Sort for a reader familiar with the old code: motivation and familiar entry points, then dependencies/data flow and supporting changes—not filename order. Number components in that order using ordinary titles such as `17. The notification for loop`, not coded IDs like `C017`. Keep these numbers consistent across artifacts and discussion. Add one unchecked Markdown checkbox per component. Tightly coupled components may share a step but retain individual explanations and checkboxes.
5. **`summary.md`:** Write a very brief architectural overview: purpose, old-to-new design, interacting parts, rationale, main tradeoff, alternatives, and whether this is a usual industry approach under comparable constraints.

Distinguish documented author intent, inferred rationale, and your assessment; ground claims in code and discussion, including industry comparisons. Flag weak justifications, unanswered questions, and bugs. Verify artifact consistency and complete coverage before presenting anything beyond operational updates or blocking questions.

## Feature PR: conversation

1. Present the summary, classification, and artifact paths. Ask explicitly for approval to begin the component explanations, then wait.
2. Walk through the ordered justifications one step at a time. Label each component's numbered title with its uppercase classification, for example `17. The notification for loop — CHANGED+MOVED`. Introduce its file/function location, role, and how execution reaches it or connects it to the previous change. Include a focused code excerpt showing the relevant loop, branch, signature, or before/after change—enough to recognize the real code, not an entire long function—then explain its rationale.
3. Answer any number of questions without advancing. **Check off and advance past a component only after the user explicitly approves that specific change or says they are done requesting changes for it.** Ask for that confirmation and wait; a generic “next” is insufficient. For grouped steps, confirmation must cover every component.
4. Update the artifact checklist after confirmation. Keep it out of the conversation: show only compact progress such as `5/17 changes` when presenting a step or recording completion, not a pending-review footer after every reply. “Done requesting changes” does not imply agreement with the author or resolution of recorded requests. Correct artifacts as needed, adding missing components unchecked and reopening materially corrected explanations.
5. Once all components are checked and coverage is verified, show the final count and briefly recap outstanding questions and requested changes.

### Requested changes

When the user explicitly rejects a change or requests an alternative, append it to **`pr-<number>-requested-changes.md` in the invocation working directory**, not the temporary directory. Create only when needed; preserve existing content and use a repository-qualified name if an existing file belongs to another repository.

Use one short, actionable bullet per request, with just enough location and context for the author to fix it. No mandatory fields, IDs, or elaborate template. Ask when the desired outcome is unclear. Exploratory questions and your own concerns are not user requests; resolve recorded requests only with user confirmation.

## Style

Be concise, direct, and concrete. Reduce overload through pacing and semantic grouping, not omissions. Avoid reassurance, flattery, and LLM/meta language such as “I overstated…” or “you are completely right to question…”. Correct factual explanations directly.
