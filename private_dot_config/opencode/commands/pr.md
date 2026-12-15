---
description: Understand a PR's architecture and changes through a guided review
model: openai/gpt-6.1-sol
subagent: false
---

Help the user review pull request $ARGUMENTS in the current repository. Expected usage: `/pr 1522`.

The goal is to understand the architecture and moving parts without being overwhelmed by a large diff. This is not a line-by-line code review; that happens on GitHub. Do not edit implementation code or publish GitHub reviews, comments, or approvals unless separately requested.

## Establish scope

- Assume the GitHub CLI (`gh`) is available and authenticated, including `gh api`. Do not perform availability or authentication preflight checks or ask the user to authenticate. Validate the PR number and determine the repository from the working directory. Use `gh` and `gh api` to read the PR metadata, full diff, commits, relevant discussion, and base/head code. If a request actually fails or repository identity cannot be determined, report the specific blocker and ask only for what is needed rather than guessing.
- Review the actual PR base-to-head changes, not unrelated local changes. Preserve the user's work; do not switch branches or overwrite files to inspect a PR. Record the base and head commit SHAs used for this review.
- Classify the PR by the number of distinct OTHER PRs merged into it:
  - **Integration PR:** more than one other PR merged into it.
  - **Feature PR:** zero or one other PR merged into it.
- Establish that count from merge history and PR metadata, corroborating squash/rebase merges when applicable. Count only constituent PRs incorporated into this PR's changes; exclude base-branch history, base-sync merges, mere references, linked issues, and duplicate references to the same PR. Do not classify by file count, commit count, title, or size. If evidence leaves the classification uncertain, ask the user.

## Integration PR workflow

Review normally for correctness, edge cases, and especially interactions between the constituent PRs. Trace cross-PR contracts, API shapes, call sites, data flow, initialization/order dependencies, and conflicting assumptions to catch bugs and API misalignments.

Report actionable findings with file locations, evidence, and impact, most important first. Distinguish verified problems from unresolved questions. If no issues are found, say so and identify meaningful verification limits. The feature-PR preparation files and approval-gated walkthrough below are not required for integration PRs.

## Feature PR workflow

Complete all preparation below before starting the explanatory conversation. Brief operational updates or questions needed to obtain access or resolve scope are allowed, but do not stream the explanation while preparing it.

### 1. Inventory the components

Create a unique temporary review directory under `/tmp/opencode/`, including the repository identity and PR number in its name. Keep these review artifacts out of the working tree.

Read the complete diff and enough of the old code, surrounding implementation, and call sites to explain every changed part. Do not rely on a truncated diff. Include tests, configuration, dependency changes, documentation, generated artifacts, and deletions in the coverage accounting; do not silently skip files. Mechanical or generated changes may be grouped if their scope and provenance are explained.

Create `components.md` in that temporary directory. A component is a semantically atomic moving part, not necessarily a whole file or function: it may be a function, loop, constant definition, branch, schema, call-site change, or another meaningful unit.

For each component, assign a stable identifier such as `C001`, give it a descriptive name, and explain its role. Record old/new file paths and relevant locations, plus relationships to other components. Add a file/hunk coverage checklist mapping the entire diff to component IDs so no portion is omitted.

### 2. Classify the components

Update the same `components.md`, classifying every component as:

- **New**
- **Deleted**
- **Moved/changed** (specify moved, changed, or both)

Match old and new implementations semantically: do not present a relocation or refactoring as unrelated deletion and addition. Split components further when needed to explain distinct changes.

### 3. Justify each change

Create `justifications.md` in the same temporary directory, using the stable IDs and names from `components.md`.

For each component:

- **Deleted:** explain why it was deleted, what responsibility disappears or replaces it, and why removal does not leave a gap.
- **Moved/changed:** explain why it moved, from where to where, and why its behavior or structure changed, as applicable. Explicitly mark any inapplicable part. Contrast the old and new responsibilities and relevant callers/contracts.
- **New:** explain why something new was needed and why existing code could not simply be reused. Inspect plausible existing implementations before making that claim; if reuse seems possible, identify the alternative and tradeoff rather than inventing a justification.

Ground explanations in the code and available PR discussion. Separate documented author intent, inferred rationale, and your assessment. Do not invent intent or assume that every change is justified; flag unanswered questions, questionable choices, and concrete bugs.

### 4. Order the explanation

Update `justifications.md` to put the explanations in the most understandable order for an outside reader who knows the old code. Start with the motivating need and familiar entry points, then follow dependencies/data flow into supporting changes and verification. Do not default to diff or filename order.

Maintain a Markdown progress checklist in this file with one checkbox per component ID, in walkthrough order. Every component change must be read and explained to the user, with no silent omissions or duplicate explanations. A tightly related group can be a single step only when it represents one coherent semantic change; retain a separate checkbox for each included component and explicitly explain each one.

Use `- [ ] C001 — Name` until the component has been fully explained and the user either explicitly approves that specific change or explicitly says they are done requesting changes for that specific change. Only then use `- [x] C001 — Name`. Annotate current or disputed items without checking them off. Preparing the files, reading code internally, merely mentioning a component, answering questions, or recording requested changes does not count as completing it. A generic request to continue is not sufficient confirmation.

### 5. Summarize the architecture

Create `summary.md` in the same temporary directory. Keep it very brief:

- What the feature does and the central architectural change from the old code.
- The main moving parts and how they interact.
- Why this architecture was chosen, its main tradeoff, and plausible alternatives.
- Whether this is a usual industry approach to similar features, and under what constraints. Distinguish established patterns from project-specific choices; qualify uncertainty rather than claiming unsupported consensus.

Verify that all three files exist, the justifications reference the component inventory consistently, and the coverage checklist accounts for the complete diff before presenting the summary.

## Approval-gated conversation

1. First present only the brief architectural summary, the PR classification, and the paths to the preparation files. Ask explicitly whether the user approves moving on to the component explanations, then stop and wait.
2. Questions are not approval. Answer as many rounds of questions as needed about the current summary or step. Do not advance until the user explicitly approves proceeding.
3. After the summary is approved, present only the first ordered justification step. Identify its component ID(s), anchor it in the old code, explain the change and rationale concisely, and include useful file references. Ask for explicit approval to continue, then stop and wait.
4. Repeat one step at a time in the order recorded in `justifications.md`. Before checking off or advancing past a component, require explicit approval of that specific change or an explicit statement that the user is done requesting changes for that specific change. Ask which of these applies rather than accepting generic permission to continue. If the user disputes a change, record their requested changes and remain on it until this condition is met. Being done requesting changes permits advancement without implying agreement with the author's implementation or resolution of recorded requests. For grouped steps, obtain confirmation covering each included component; do not infer approval of the others from approval of one.
5. Update the component checkboxes after each approval or dispute. At the start of each walkthrough step, show progress as `N/M component changes completed` and display that step's component checkboxes. After approval, show the newly checked items and updated count. Keep the artifacts consistent if discussion exposes a mistaken explanation, missing component, or better ordering; add missing components as unchecked and reopen affected items if a material correction needs explanation.
6. Finish only after every component change has been read and explained to the user and the user has either approved that specific change or explicitly said they are done requesting changes for it. Verify that every component ID in `components.md` has a checked entry in `justifications.md` and that the full diff coverage checklist has no gaps. Show the final completed checklist and count. Briefly recap unresolved questions and requested changes, with the persistent file path if one was created.

### Requested changes

If the user explicitly disagrees with an author's change or requests a different implementation, record it in a **non-temporary** Markdown file named `pr-<number>-requested-changes.md` in the working directory where this command was invoked.

Create this file only when needed. Preserve existing content; if an existing file belongs to another repository's PR, use a repository-qualified filename instead. Identify the repository, PR, and reviewed head SHA, and append entries with component IDs, relevant paths, the user's objection, the requested outcome, and unresolved details. If the user rejects a change but has not specified a replacement, record that and ask rather than inventing one. Do not treat exploratory questions or your own concerns as user-requested changes. Do not mark an entry resolved without user confirmation.

### Style and boundaries

- Focus on understanding, not exhaustive line-by-line narration.
- Be concise, direct, and concrete. Use Markdown checkboxes as the mandatory component-by-component review progress tracker described above, not as optional decoration.
- Avoid reassurance, flattery, and LLM/meta language such as "I overstated..." or "you are completely right to question...". Explain the code or correct the factual explanation directly.
- Never skip parts of the PR to shorten the walkthrough. Reduce overload through semantic grouping and pacing, not omissions.
- Do not implement requested changes during this walkthrough unless the user separately asks.
