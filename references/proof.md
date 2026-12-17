# Proof strength: characterization test, mutation spot-check

Read this only when the changed code paths are weakly covered (re-verify step 2 of `SKILL.md`).

Green tests prove only what they cover. Two ways to strengthen the evidence:

## Characterization test

Before touching the code, pin its observable outputs (return values, emitted calls, written data) in a small test. Run it green on the original, apply the cleanup, run it again. Keep it only if the repo wants such tests; otherwise remove it and mention it in the report.

## Mutation spot-check

Shows whether the tests notice a deliberate break. Do it yourself, without a subagent, and never in the user's working tree.

1. Copy the working tree, installed dependencies and untracked files included: `tmp=$(mktemp -d)`; `cp -R . "$tmp/copy"`.
2. Put a syntax error into the changed file of the copy and run the affected tests there. Still green → they load the code from somewhere else (an editable install, an absolute link), and this check proves nothing: say so and stop. Otherwise take the error out.
3. Break one changed line on purpose (flip a condition, drop a call) and run the affected tests again.
4. `rm -rf "$tmp"`. Run no git command in the copy: in a linked worktree it would reach the real repository.

Tests still green after the break → neutrality is weakly evidenced; say so in the report.
