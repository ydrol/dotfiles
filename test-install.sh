#!/usr/bin/env bash
# Exercises install.sh against a throwaway fake $HOME. Run after any change
# to install.sh: ./test-install.sh
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
install_sh="$script_dir/install.sh"
fake_home="$(mktemp -d)"
trap 'rm -rf "$fake_home"' EXIT

failures=0

run_install() {
    HOME="$fake_home" bash "$install_sh"
}

pass() { echo "  ok   - $1"; }
fail() { echo "  FAIL - $1"; failures=$((failures + 1)); }

assert_summary() {
    local output="$1" linked="$2" backed_up="$3" skipped="$4" label="$5"
    if grep -q "done: ${linked} linked, ${backed_up} backed up, ${skipped} already up to date" <<<"$output"; then
        pass "$label"
    else
        fail "$label (unexpected summary: $(tail -n1 <<<"$output"))"
    fi
}

skills_src="$script_dir/files/.claude/skills"
skills_home="$fake_home/.claude/skills"
mapfile -t skill_dirs < <(find "$skills_src" -mindepth 2 -maxdepth 2 -name SKILL.md -printf '%h\n' | sort)
all_files=$(find "$script_dir/files" \( -type f -o -type l \) | wc -l)
skill_files=0
for d in "${skill_dirs[@]}"; do
    skill_files=$((skill_files + $(find "$d" \( -type f -o -type l \) | wc -l)))
done
file_count=$((all_files - skill_files + ${#skill_dirs[@]}))

echo "=== fresh install ==="
out="$(run_install)"
assert_summary "$out" "$file_count" 0 0 "fresh install links every file, backs up nothing"

echo "=== re-run: fully idempotent, including broken symlinks in files/ ==="
out="$(run_install)"
assert_summary "$out" 0 0 "$file_count" "re-run touches nothing"

echo "=== existing symlink written with different (but equivalent) link text is left alone ==="
rm "$fake_home/.zshrc"
ln -s "$(realpath --relative-to="$fake_home" "$script_dir/files/.zshrc")" "$fake_home/.zshrc"
out="$(run_install)"
if grep -q '\.zshrc' <<<"$out"; then
    fail "relative-path symlink to the same target got touched"
else
    pass "relative-path symlink to the same target is recognized as up to date"
fi

echo "=== a real file already at the target gets backed up, not overwritten ==="
rm "$fake_home/.bashrc"
echo "# pre-existing user content" > "$fake_home/.bashrc"
out="$(run_install)"
backup="$(find "$fake_home" -maxdepth 1 -name '.bashrc.*.old*')"
if [[ -n "$backup" ]] && grep -q "pre-existing user content" "$backup" && [[ -L "$fake_home/.bashrc" ]]; then
    pass "pre-existing regular file backed up and replaced with symlink"
else
    fail "pre-existing regular file was not backed up correctly"
fi
if grep -q "diff \"$backup\"" <<<"$out"; then
    pass "divergent backup content surfaced as a diff command"
else
    fail "divergent backup content was not surfaced"
fi

echo "=== a symlink pointing at the wrong target gets backed up, not left alone ==="
rm "$fake_home/.gitconfig"
echo "other content" > "$fake_home/.other_gitconfig"
ln -s "$fake_home/.other_gitconfig" "$fake_home/.gitconfig"
out="$(run_install)"
backup="$(find "$fake_home" -maxdepth 1 -name '.gitconfig.*.old*')"
if [[ -n "$backup" ]] && [[ "$(readlink "$fake_home/.gitconfig")" == "$script_dir/files/.gitconfig" ]]; then
    pass "symlink pointing elsewhere backed up and replaced with correct symlink"
else
    fail "symlink pointing elsewhere was not backed up correctly"
fi

echo "=== each skill is linked as a whole directory ==="
bad=0
for d in "${skill_dirs[@]}"; do
    t="$skills_home/$(basename "$d")"
    [[ -L "$t" && "$(readlink "$t")" == "$d" ]] || bad=$((bad + 1))
done
if [[ "$bad" -eq 0 && ${#skill_dirs[@]} -gt 0 ]]; then
    pass "all ${#skill_dirs[@]} skills linked as directories"
else
    fail "$bad skill(s) not linked as a directory"
fi

skill="${skill_dirs[0]}"
skill_name="$(basename "$skill")"

echo "=== a per-file skill layout from an older install is replaced, not backed up ==="
rm "$skills_home/$skill_name"
mkdir "$skills_home/$skill_name"
for f in "$skill"/*; do
    ln -s "$f" "$skills_home/$skill_name/$(basename "$f")"
done
out="$(run_install)"
if [[ -L "$skills_home/$skill_name" ]] && ! grep -q "^backed up" <<<"$out"; then
    pass "per-file links removed and replaced with a directory link"
else
    fail "per-file skill layout was not migrated cleanly"
fi

echo "=== a real skill directory is backed up outside ~/.claude/skills ==="
rm "$skills_home/$skill_name"
mkdir "$skills_home/$skill_name"
echo "local skill content" > "$skills_home/$skill_name/SKILL.md"
out="$(run_install)"
backup="$(find "$fake_home/.claude/skills-backup" -maxdepth 1 -name "$skill_name.*.old*" 2>/dev/null)"
if [[ -n "$backup" ]] && grep -q "local skill content" "$backup/SKILL.md" \
    && [[ -L "$skills_home/$skill_name" ]] \
    && [[ -z "$(find "$skills_home" -maxdepth 1 -name '*.old*')" ]]; then
    pass "real skill directory moved to skills-backup and replaced with a link"
else
    fail "real skill directory was not backed up correctly"
fi

echo "=== steady state after all the above ==="
out="$(run_install)"
assert_summary "$out" 0 0 "$file_count" "converges back to fully idempotent"

echo
if [[ "$failures" -eq 0 ]]; then
    echo "all tests passed"
else
    echo "$failures test(s) failed"
    exit 1
fi
