# AGENTS.md

This repo holds templates for herdr-core (CLI: `hc`, not the older `herdr`). Each file in `templates/` is one agent role. `just install` symlinks `templates/*.md` into `~/.config/herdr-core/templates/` and `settings/*.json` (shared Claude permission settings, loaded with `--settings`) into `~/.config/herdr-core/hc-templates/`.

## Where the real documentation is

Don't guess at `hc` behavior. Read the current docs first:

- `hc --skill` is the full `hc` manual (delegating tasks, waiting, reports, remote machines, cleanup).
- `hc templates` lists the templates `hc` currently sees, as JSON with `name`, `description` and `command`.
- `hc run --help` and `hc <command> --help` give exact arguments.
- `herdr-app --skill` covers the Herdr window (spaces, tabs, layouts, mods).
- The `herdr-core` skill points at the same manual.

If this file and `hc --skill` disagree, `hc --skill` wins.

## Template format

A template is `templates/<name>.md`:

```markdown
---
name: <name>
description: <one line: when to use it and what it does>
command: <program and flags to launch, including the model>
---

<Instructions for the agent, written to it in the second person.>
```

- `name` should match the filename and is what callers pass to `hc run`.
- `description` is what `hc templates` shows, so write it as a "use this when..." line.
- `command` is launched as an interactive agent. Never use one-shot print modes like `-p`, because agents must stay watchable and steerable.
- When a template is launched with a task, `hc` combines the body with that task into the agent's first message.

## Writing a good template

- State scope and limits first: what the agent may and may not change, and that it must not start other agents unless the role needs it.
- Enforce limits in `command` when you can, such as `--disallowedTools`. Prose alone is weaker.
- Tell the agent how to report: send results to the caller with `hc send <caller> "..."`, and write long output to a file and send the path. Tell it to report once when done or stuck.
- Put the caller's address in the task, not the template. Callers pass `$HC_TERMINAL_ID` when they launch.
- Give an output format (verdict, ordered findings with `file:line`) so callers can act on the result.
- Pin models explicitly in `command`.
- Start Claude agents with `--permission-mode auto`. `just check` enforces it.
- Use `~/worktrees/<repo>/` for any worktrees a template creates, and have it clean them up.
- Keep each template to one role. Don't write one template that does several jobs.

## Workflow

1. Add or edit `templates/<name>.md`.
2. Run `just install` to link it, then `hc templates` to confirm it appears.
3. Try it with `hc run --bg --name <x> <template> "<task>"` on a small, safe task. Check `first_message.sent` in the result.
4. Clean up with `hc kill <x>; hc rm <x>`.
5. Run `just ci` before you commit. It runs the same lint, format and security checks as CI and the git hooks (`just hooks` installs them).

Only `.md` files in `templates/` and `.json` files in `settings/` are installed. Don't edit `~/.config/herdr-core/templates/` or `~/.config/herdr-core/hc-templates/` directly; the files there are symlinks back to this repo.
