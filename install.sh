#!/usr/bin/env bash
# Symlinks everything under files/ into the matching path under $HOME,
# backing up anything already there. Safe to re-run.
#
# Files are linked one by one, so managed and unmanaged files can share a
# directory. Claude skills are the exception: each directory under
# files/.claude/skills that holds a SKILL.md is linked whole, so adding,
# renaming or deleting a file inside a skill needs no re-run.
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
files_dir="$script_dir/files"
target_home="${HOME}"
stamp="$(date +%y%m%d)"

skills_rel=".claude/skills"
skills_src="$files_dir/$skills_rel"
# Claude Code loads every directory under ~/.claude/skills as a skill, so a
# backed-up skill left beside the live one would load as a duplicate.
skills_backup_dir="$target_home/.claude/skills-backup"

if [[ ! -d "$files_dir" ]]; then
    echo "error: $files_dir not found" >&2
    exit 1
fi

installed=0
skipped=0
backed_up=0
declare -a backups=()

backup_path() {
    local target="$1"
    local dest_dir="${2:-$(dirname "$target")}"
    local candidate="$dest_dir/$(basename "$target").${stamp}.old"
    local n=1
    while [[ -e "$candidate" || -L "$candidate" ]]; do
        candidate="$dest_dir/$(basename "$target").${stamp}.old.${n}"
        n=$((n + 1))
    done
    printf '%s' "$candidate"
}

move_aside() {
    local target="$1"
    local dest_dir="${2:-}"
    local backup
    [[ -n "$dest_dir" ]] && mkdir -p "$dest_dir"
    backup="$(backup_path "$target" "$dest_dir")"
    mv "$target" "$backup"
    echo "backed up ~/${target#"$target_home"/} -> $backup"
    backed_up=$((backed_up + 1))
    backups+=("$backup|$target")
}

is_skill_dir() {
    [[ -f "$1/SKILL.md" ]]
}

in_skill_dir() {
    local rel="$1"
    local name
    [[ "$rel" == "$skills_rel"/*/* ]] || return 1
    name="${rel#"$skills_rel"/}"
    name="${name%%/*}"
    is_skill_dir "$skills_src/$name"
}

# True for a skill directory left by an older install that linked each file.
holds_only_links_into() {
    local dir="$1" src="$2" entry
    while IFS= read -r -d '' entry; do
        [[ -L "$entry" ]] || return 1
        [[ "$(realpath -m "$entry")" == "$src"/* ]] || return 1
    done < <(find "$dir" -mindepth 1 ! -type d -print0)
}

remove_link_tree() {
    local dir="$1"
    find "$dir" -mindepth 1 -type l -exec rm {} +
    find "$dir" -depth -type d -exec rmdir {} +
}

link_target() {
    local src="$1" target="$2" backup_dir="${3:-}"
    local rel="${target#"$target_home"/}"
    local dir
    dir="$(dirname "$target")"

    # mkdir -p fails with "File exists" when a path component is a dangling
    # symlink (points to a missing/non-dir target). Back it up out of the way.
    if [[ -L "$dir" && ! -d "$dir" ]]; then
        move_aside "$dir"
    fi
    mkdir -p "$dir"

    if [[ -L "$target" ]] && [[ "$(realpath -m "$target")" == "$(realpath -m "$src")" ]]; then
        skipped=$((skipped + 1))
        return
    fi

    if [[ -d "$src" && -d "$target" && ! -L "$target" ]] && holds_only_links_into "$target" "$src"; then
        remove_link_tree "$target"
        echo "removed  per-file links in ~/$rel"
    elif [[ -e "$target" || -L "$target" ]]; then
        move_aside "$target" "$backup_dir"
    fi

    ln -s "$src" "$target"
    echo "linked   ~/$rel -> $src"
    installed=$((installed + 1))
}

while IFS= read -r -d '' src; do
    rel="${src#"$files_dir"/}"
    in_skill_dir "$rel" && continue
    link_target "$src" "$target_home/$rel"
done < <(find "$files_dir" \( -type f -o -type l \) -print0)

if [[ -d "$skills_src" ]]; then
    for skill in "$skills_src"/*/; do
        skill="${skill%/}"
        is_skill_dir "$skill" || continue
        link_target "$skill" "$target_home/$skills_rel/$(basename "$skill")" "$skills_backup_dir"
    done
fi

echo
echo "done: $installed linked, $backed_up backed up, $skipped already up to date"

diverged=()
for pair in "${backups[@]+"${backups[@]}"}"; do
    backup="${pair%%|*}"
    target="${pair#*|}"
    [[ -f "$backup" && -f "$target" ]] || continue
    diff -q "$backup" "$target" >/dev/null 2>&1 || diverged+=("$backup" "$target")
done

if [[ ${#diverged[@]} -gt 0 ]]; then
    echo
    echo "backed-up files whose content differs from what was just installed:"
    for ((i = 0; i < ${#diverged[@]}; i += 2)); do
        echo "  diff \"${diverged[i]}\" \"${diverged[i + 1]}\""
    done
fi
