target := env_var('HOME') / ".config/herdr-core/templates"
settings_target := env_var('HOME') / ".config/herdr-core/hc-templates"

# List recipes
default:
    @just --list

# Check, symlink templates/*.md and settings/*.json into ~/.config/herdr-core/, confirm hc loads them
install: check-files
    mkdir -p "{{ target }}" "{{ settings_target }}"
    stow --dir "{{ justfile_directory() }}" --target "{{ target }}" --restow \
        --ignore='^(?!.*\.md$).*' templates
    stow --dir "{{ justfile_directory() }}" --target "{{ settings_target }}" --restow \
        --ignore='^(?!.*\.json$).*' settings
    @just check-hc

# Remove the symlinks created by install
uninstall:
    [ ! -d "{{ target }}" ] || stow --dir "{{ justfile_directory() }}" --target "{{ target }}" --delete \
        --ignore='^(?!.*\.md$).*' templates
    [ ! -d "{{ settings_target }}" ] || stow --dir "{{ justfile_directory() }}" --target "{{ settings_target }}" --delete \
        --ignore='^(?!.*\.json$).*' settings

# Validate templates and confirm hc loads the installed ones
check: check-files check-hc

# Install the pre-commit and pre-push git hooks (see .pre-commit-config.yaml)
hooks:
    pre-commit install --install-hooks

# Run every lint, format and security check that CI runs (needs trivy and trufflehog)
ci:
    pre-commit run --all-files --show-diff-on-failure
    pre-commit run --all-files --show-diff-on-failure --hook-stage manual

# Validate each template's frontmatter
check-files:
    #!/usr/bin/env bash
    set -euo pipefail
    status=0 found=0
    for f in "{{ justfile_directory() }}"/templates/*.md; do
        [ -e "$f" ] || continue
        found=1
        base="$(basename "$f" .md)"
        fm="$(awk 'NR==1 && $0!="---"{exit} NR>1 && $0=="---"{exit} NR>1{print}' "$f")"
        if [ -z "$fm" ]; then echo "$f: missing frontmatter"; status=1; continue; fi
        for key in name description command; do
            grep -q "^$key: ." <<<"$fm" || { echo "$f: missing '$key'"; status=1; }
        done
        name="$(sed -n 's/^name: *//p' <<<"$fm")"
        [ "$name" = "$base" ] || { echo "$f: name '$name' does not match filename '$base'"; status=1; }
        cmd="$(sed -n 's/^command: *//p' <<<"$fm")"
        bare="$(sed -E 's/"[^"]*"//g; s/'"'"'[^'"'"']*'"'"'//g' <<<"$cmd")"
        grep -Eq '(^| )(-p|--print)( |$)' <<<"$bare" && { echo "$f: command uses a one-shot print mode"; status=1; }
        grep -Eq -- '--model +claude-[a-z0-9-]+' <<<"$cmd" || { echo "$f: command does not pin a full model ID"; status=1; }
        if grep -Eq '^claude( |$)' <<<"$cmd"; then
            grep -Eq -- '--permission-mode +auto( |$)' <<<"$cmd" || { echo "$f: command does not start in auto mode (--permission-mode auto)"; status=1; }
        fi
        for s in $(grep -Eo -- '--settings +~/\.config/herdr-core/hc-templates/[^ ]+' <<<"$cmd" | sed 's|.*/hc-templates/||'); do
            [ -f "{{ justfile_directory() }}/settings/$s" ] || { echo "$f: --settings file settings/$s not in repo"; status=1; }
        done
    done
    for j in "{{ justfile_directory() }}"/settings/*.json; do
        [ -e "$j" ] || continue
        python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$j" || { echo "$j: invalid JSON"; status=1; }
    done
    [ "$found" -eq 1 ] || { echo "no templates found in templates/"; exit 1; }
    [ "$status" -eq 0 ] && echo "template files ok"
    exit "$status"

# Confirm hc loads every installed template
check-hc:
    #!/usr/bin/env bash
    set -euo pipefail
    command -v hc >/dev/null || { echo "hc not found; skipping load check"; exit 0; }
    [ -d "{{ target }}" ] || { echo "not installed; skipping load check"; exit 0; }
    loaded="$(hc templates --json | python3 -c 'import json,sys; print("\n".join(t["name"] for t in json.load(sys.stdin)["templates"]))')"
    status=0
    for f in "{{ target }}"/*.md; do
        [ -e "$f" ] || continue
        base="$(basename "$f" .md)"
        grep -qx "$base" <<<"$loaded" || { echo "hc did not load installed template '$base'"; status=1; }
    done
    [ "$status" -eq 0 ] && echo "hc loads all installed templates"
    exit "$status"
