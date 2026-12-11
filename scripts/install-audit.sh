#!/usr/bin/env bash
set -euo pipefail

repo_path="${1:-$(pwd)}"
force="${FORCE:-0}"

source_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
target_root="$(cd "$repo_path" && pwd)"

workflow_source="$source_root/.github/workflows/biweekly-audit.yml"
workflow_target_dir="$target_root/.github/workflows"
workflow_target="$workflow_target_dir/biweekly-audit.yml"

# Earlier versions of this installer copied these skills into the target
# repository. The workflow now installs them from the 115dkk-skills plugin,
# so those copies are out of date and are removed on a forced reinstall.
old_skills=(improve-codebase-architecture tech-debt-audit resolve-audit tdd)
old_skill_paths=()
for skill in "${old_skills[@]}"; do
  if [[ -e "$target_root/.claude/skills/$skill" ]]; then
    old_skill_paths+=("$target_root/.claude/skills/$skill")
  fi
done

if [[ -e "$workflow_target" && "$force" != "1" ]]; then
  echo "Workflow already exists: $workflow_target. Re-run with FORCE=1 to overwrite." >&2
  exit 1
fi

if [[ ${#old_skill_paths[@]} -gt 0 && "$force" != "1" ]]; then
  echo "Skill copies from an earlier install were found:" >&2
  printf '  %s\n' "${old_skill_paths[@]}" >&2
  echo "The workflow now installs the skills from the 115dkk-skills plugin. Re-run with FORCE=1 to delete these copies." >&2
  exit 1
fi

mkdir -p "$workflow_target_dir"
cp -f "$workflow_source" "$workflow_target"

# The ${a[@]+...} form keeps bash 3.2 (macOS) from treating an empty
# array as unbound under set -u.
for path in ${old_skill_paths[@]+"${old_skill_paths[@]}"}; do
  rm -rf "$path"
  echo "Removed skill copy from an earlier install: $path"
done

cat <<EOF
Installed the audit workflow into $target_root
Next steps:
  1. Commit .github/workflows/biweekly-audit.yml (and the removed .claude/skills copies, if any)
  2. Add GitHub Actions secret CLAUDE_CODE_OAUTH_TOKEN
  3. Set Actions workflow permissions to Read and write
  4. To resolve audit issues, install the plugin in Claude Code:
       /plugin marketplace add 115dkk/agent-skills
       /plugin install 115dkk-skills@115dkk
     then run /115dkk-skills:resolve-audit with the issue number
EOF
