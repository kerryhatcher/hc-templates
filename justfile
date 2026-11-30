target := env_var('HOME') / ".config/herdr-core/templates"

# List recipes
default:
    @just --list

# Symlink every ./templates/*.md into ~/.config/herdr-core/templates/
install:
    mkdir -p "{{target}}"
    stow --dir "{{justfile_directory()}}" --target "{{target}}" --restow \
        --ignore='^(?!.*\.md$).*' templates

# Remove the symlinks created by install
uninstall:
    stow --dir "{{justfile_directory()}}" --target "{{target}}" --delete \
        --ignore='^(?!.*\.md$).*' templates
