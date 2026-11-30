# hc-templates

Agent templates for [herdr-core](https://github.com/herdrdev/herdr-core) (`hc`). Each file in
`templates/` is one role that `hc run <name> "<task>"` can start.

| Template | What it does |
| --- | --- |
| `peer-reviewer` | Quick read-only review of uncommitted or unpushed changes before a push. |
| `pr-reviewer` | Thorough read-only review of an open PR in its own git worktree. |

## Install

Needs [`just`](https://github.com/casey/just) and [GNU Stow](https://www.gnu.org/software/stow/)
(`brew install just stow`).

```sh
just install    # check, then symlink templates/*.md and settings/*.json into ~/.config/herdr-core/
just check      # validate frontmatter and settings JSON, and confirm hc loads them
just uninstall  # remove the symlinks
```

Edits to files in `templates/` and `settings/` take effect immediately through
the symlinks. Run `just install` again after adding or renaming a file.

The reviewers pass `--add-dir ~/worktrees`, and Claude asks whether to trust a
folder the first time it's added. Until you trust it, every launch stops on that
prompt and hc reports `first_message.sent: false`. Trust it once so the answer
lasts:

```sh
mkdir -p ~/worktrees && cd ~/worktrees && claude   # choose "Yes", then exit
```

## Use

```sh
hc run --bg --name review --cwd /path/to/repo peer-reviewer \
  "Review my unpushed changes. Report with hc send $HC_TERMINAL_ID."
hc run --bg --name pr --cwd /path/to/repo pr-reviewer \
  "Review PR #42. Report with hc send $HC_TERMINAL_ID."
```

## Writing a template

See [AGENTS.md](AGENTS.md) for the template format and conventions.
`just check` enforces the basics: a `name` matching the filename, a
`description`, and a `command` that pins a full model ID and doesn't use a
one-shot print mode.

### Permissions

Reviewers run Claude in its default permission mode with an allowlist of the
commands their instructions use. Anything outside the list stops and waits for
a person, which hc reports as `blocked`.

- `settings/reviewer.json` holds the rules both reviewers share: the allow
  list of read-only commands and the deny list of tools and write commands.
  Templates load it with `--settings ~/.config/herdr-core/hc-templates/reviewer.json`.
- Each template's `--allowedTools` adds only its own commands, such as its
  worktree name pattern or `gh pr` reads.

When you add a command to a template's instructions, add it to one of these.
Bare commands need their own rule (`Bash(git diff)` as well as
`Bash(git diff *)`). Inside `command`, write `$` as `\$`, because hc runs it
through `sh -c`. The JSON file needs no escaping.

Known limits of the allowlist:

- Patterns are prefix matches, so `tee /tmp/hc-reviews/*` would also accept
  extra file arguments, `git diff|log|show *` would accept `--output=<file>`,
  and `git fetch *` would accept a `<src>:<dst>` refspec that writes a local
  branch. The prose rules cover these, not the tool settings.
- Commands that use a token prefix (`GH_TOKEN="$(gh auth token ...)" gh ...`)
  or a one-off credential helper for `git fetch`, both needed for
  `github.com/kerryhatcher/*`, don't match and will prompt.
