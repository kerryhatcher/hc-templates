# hc-templates

Agent templates for [herdr-core](https://github.com/herdrdev/herdr-core) (`hc`). Each file in
`templates/` is one role that `hc run <name> "<task>"` can start.

| Template | What it does |
| --- | --- |
| `peer-reviewer` | Quick read-only review of uncommitted or unpushed changes before a push. |
| `pr-reviewer` | Thorough read-only review of an open PR in its own git worktree. |
| `rust-reviewer` | Read-only review of a Rust crate or workspace against the [rusty-dev](https://github.com/kerryhatcher/rusty-dev) standards, using bessemer and cargo checks. |
| `backlog-manager` | Backlog manager (Opus). Takes a GitHub issue, a list of issues or a milestone, works out dependencies and what can run in parallel, splits the issues into waves, and hands each wave to `lead-dev`. Read-only on code and GitHub. |
| `lead-dev` | Senior polyglot lead (Sonnet). Doesn't write code: plans the work, runs a team of dev agents, each in its own worktree under `~/worktrees/<repo>/`, guides them, and reviews every branch before it's pushed or opened as a PR. |
| `python-dev` | Python developer (Haiku) on a lead's team. |
| `rust-dev` | Rust developer (Haiku), held to the rusty-dev standards. |
| `js-dev` | JavaScript/TypeScript developer (Haiku) for Node or Bun. |
| `webui-dev` | Web UI developer (Haiku) that designs with the impeccable skill. |
| `shell-dev` | Bash/Zsh developer (Haiku). |
| `terraform-dev` | Terraform/OpenTofu developer (Haiku). Writes and validates code; never applies or touches state. |
| `ci-dev` | CI/CD developer (Haiku) for GitHub Actions and other pipelines. Lints with actionlint and zizmor; never triggers runs or touches secrets. |

The `*-dev` templates are meant to be started by `lead-dev`, which gives each
one a worktree, a branch (`dev/<name>`) and a brief. Devs commit on their
branch but can't push, open PRs, stash or start agents. Only the lead pushes,
and only after its review approves the branch and the task allows a push.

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

`peer-reviewer`, `pr-reviewer` and `lead-dev` pass `--add-dir ~/worktrees`, and dev agents start inside it, and Claude asks whether to trust a
folder the first time it's added. Until you trust it, every launch stops on that
prompt and hc reports `first_message.sent: false`. Trust it once so the answer
lasts:

```sh
mkdir -p ~/worktrees && cd ~/worktrees && claude   # choose "Yes", then exit
```

`lead-dev` can also accept the trust prompt itself, for worktrees it has just
created for a dev (`hc keys <dev> down`, check the cursor, then `hc keys
<dev> enter`), and then relaunches that dev. It won't answer any other
prompt.

## Use

```sh
hc run --bg --name review --cwd /path/to/repo peer-reviewer \
  "Review my unpushed changes. Report with hc send $HC_TERMINAL_ID."
hc run --bg --name pr --cwd /path/to/repo pr-reviewer \
  "Review PR #42. Report with hc send $HC_TERMINAL_ID."
```

```sh
hc run --bg --name backlog --cwd /path/to/repo backlog-manager \
  "Milestone v0.3. Open one PR per issue; I'll merge them. Report with hc send $HC_TERMINAL_ID."
```

```sh
hc run --bg --name lead --cwd /path/to/repo lead-dev \
  "Add rate limiting to the API and a settings page for it. Push and open a PR when approved. Report with hc send $HC_TERMINAL_ID."
hc attach lead   # watch or steer it; Ctrl+\ detaches
```

```sh
hc run --bg --name rust --cwd /path/to/rust-project rust-reviewer \
  "Review the whole workspace at bessemer level 2. Report with hc send $HC_TERMINAL_ID."
```

`rust-reviewer` works best with the rusty-dev skills and tools installed. If
they're missing, it falls back to the published guides and lists what it
couldn't run:

```sh
npx skills add kerryhatcher/rusty-dev   # rust-dev and the platform skills
cargo install bessemer --locked         # maturity checker
cargo binstall -y cargo-nextest cargo-deny cargo-audit cargo-vet cargo-machete zizmor
```

It builds into `/tmp/hc-rust-review/<repo>/target`, not the project's
`target/`, and leaves that folder there so reruns build faster. Delete it when
you're done.

## Development

Needs [pre-commit](https://pre-commit.com/), [trivy](https://trivy.dev/),
[TruffleHog](https://github.com/trufflesecurity/trufflehog) and
[Bun](https://bun.sh/) (`brew install pre-commit trivy trufflehog oven-sh/bun/bun`).

```sh
just hooks   # install the pre-commit and pre-push git hooks
just ci      # run every check that CI runs
```

| When | Checks |
| --- | --- |
| Every commit | Whitespace, line endings and end-of-file fixes; YAML, JSON and TOML syntax; merge-conflict markers; private keys; [markdownlint](https://github.com/DavidAnson/markdownlint-cli2) (through `bunx`); [typos](https://github.com/crate-ci/typos); [actionlint](https://github.com/rhysd/actionlint) and [zizmor](https://github.com/zizmorcore/zizmor) for workflows; `just --fmt --check`; `just check-files` |
| Every push | trivy (vulnerabilities, secrets, misconfigurations) and TruffleHog (secrets in git history). A failure blocks the push. |
| GitHub Actions | All of the above, on every push to every branch and on every pull request (`.github/workflows/ci.yml`) |

TruffleHog reports only secrets that it verified as live, or couldn't verify
(`--results=verified,unknown`). trivy matches secret patterns, so it catches
the rest, but it skips files whose names look like tests.

Hook revisions and actions are pinned to commit SHAs, never tags. Three things
enforce this: `zizmor.yml` fails any action that isn't pinned to a SHA
(`actions/*` included), the repository's Actions setting requires SHA pinning,
and the TruffleHog action's container image is pinned by digest in `ci.yml`.
Dependabot updates the actions after a 7-day cooldown. It doesn't update the
TruffleHog image digest, so bump that by hand when the action moves. Update the hooks with
`pre-commit autoupdate --freeze` and bump `markdownlint-cli2@<version>` in
`.pre-commit-config.yaml` by hand. Pick releases that are at least 7 days old.

## Writing a template

See [AGENTS.md](AGENTS.md) for the template format and conventions.
`just check` enforces the basics: a `name` matching the filename, a
`description`, and a `command` that pins a full model ID and doesn't use a
one-shot print mode.

### Permissions

Every template starts Claude with `--permission-mode auto`, and `just check`
fails if one doesn't. Each reviewer also has an allowlist of the commands its
instructions use. Those run without a check. Auto mode's classifier decides
on anything else, and the deny rules always refuse.

- `settings/backlog.json` holds the backlog manager's: read-only `git` and
  `gh` (`gh api` limited to GET requests), and starting and steering a lead.
- `settings/dev.json` holds the rules all `*-dev` templates share (no push,
  PRs, stash, branch switching or agents), and `settings/lead.json` the
  lead's (no editing, committing or force-pushing; hc and read-only git on
  `~/worktrees`).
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
  `github.com/kerryhatcher/*`, don't match the allowlist, so auto mode
  decides whether they run.
