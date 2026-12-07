# GitHub working process

Agreed with the author on December 7, 2026.

## Responsibilities

The assistant develops against the current GitHub repository, checks each bounded change, commits it, and pushes it. The author pulls the update into the local Windows project and tests the result in Godot. Push authorization is already established for this development workflow.

Repository: https://github.com/Mikheil-Flammifer/the-mountain-remembers

Local project: `D:\Portfolio\the-mountain-remembers`

Development baseline: Godot 4.7.2 standard edition, GDScript, Compatibility renderer. Blender 5.3.0 is the author's installed asset-authoring tool.

## Pull and run on Windows

Close the running game and Godot editor before pulling, so the editor cannot save an older in-memory scene over an incoming file.

```powershell
Set-Location $env:TMR_PROJECT
git status --short
git pull --ff-only origin main
godot --editor --path . --rendering-method gl_compatibility
```

Press F5 in Godot. Click inside the game window if the pointer is free.

The author's persistent `TMR_PROJECT` variable is `D:\Portfolio\the-mountain-remembers`; Git and Godot command discovery were confirmed working in a new PowerShell session. New project milestones do not require reinstalling those tools.

If Git reports local changes that would be overwritten, stop and retain the message. Preserve any local scene or script changes intentionally; do not use `reset --hard`, delete the repository, or force-push as a routine fix. Commit/push the author's intended changes or agree a resolution before continuing.

## Assistant procedure

1. Fetch the current remote and read AGENTS.md, README.md, and the relevant design records.
2. Preserve existing authored work. Keep changes scoped to a small milestone.
3. Run the relevant Godot import and behavioral checks. Clearly distinguish headless checks, visual checks, and actual target-hardware measurements.
4. Recheck the remote head before publishing. Use a fast-forward update with an expected-parent check. If the author pushed meanwhile, integrate that work first.
5. Report the pushed commit, the controls/features to test, and any material limitations.

The GitHub connection does not read the author's local disk. Local changes become available to the assistant only after they are pushed or otherwise supplied.

## Checkpoints

The author can inspect history with `git log --oneline -5`. Normal changes should remain reviewable commits. Use a new corrective commit when a delivered milestone needs a fix, preserving the shared history.

Keep source `.tscn`, `.gd`, `.gd.uid`, configuration, and documentation files in Git. The existing `.gitattributes` routes binary asset formats through Git LFS. Generated `.godot/` caches and `builds/` stay excluded.
