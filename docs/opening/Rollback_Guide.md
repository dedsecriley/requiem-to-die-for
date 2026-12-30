# Rollback and safe integration

1. Never apply to a dirty working tree. Save or stash unrelated local changes first. Do not alter main or push automatically.
2. Recovery baseline: checkout its own branch or test on a fresh clone. The incremental bundle assumes the exact recovered commit e8ea8d2ef4bb587b511026c174d83c485e69d24c. Verify before fetch. If the prerequisite is absent, use the patch appropriate for your checked-out code, not force/unrelated-history merge.
3. GitHub main: create opening from your actual main after checking its SHA and full project. Use git apply --check opening-main-b4460f0.patch before applying. If HEAD differs or check fails, use Antigravity to reconcile against local source, preserving newer changes.
4. Install/verify Godot 4.8; reimport resources. Use new disposable test data (different user-data root), not the user's real saves.
5. To roll back an unmerged implementation, switch back to your previous branch. To undo the implementation commit from a clean integrated branch, git revert <opening-commit>; for uncommitted changes prefer git apply -R --check then git apply -R for the same patch. Avoid destructive resets and do not delete save files.
6. Existing project bundle is prerequisite-only; no pre-existing media copied into handover. See licensing limitations before any public distribution.
