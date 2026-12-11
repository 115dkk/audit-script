param(
    [string]$RepoPath = (Get-Location).Path,
    [switch]$Force
)

$ErrorActionPreference = "Stop"

$SourceRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$TargetRoot = Resolve-Path $RepoPath

$workflowSource = Join-Path $SourceRoot ".github\workflows\biweekly-audit.yml"
$workflowTargetDir = Join-Path $TargetRoot ".github\workflows"
$workflowTarget = Join-Path $workflowTargetDir "biweekly-audit.yml"

# Earlier versions of this installer copied these skills into the target
# repository. The workflow now installs them from the 115dkk-skills plugin,
# so those copies are out of date and are removed on a forced reinstall.
$oldSkills = @(
    "improve-codebase-architecture",
    "tech-debt-audit",
    "resolve-audit",
    "tdd"
)
$oldSkillPaths = @(
    foreach ($skill in $oldSkills) {
        $path = Join-Path $TargetRoot ".claude\skills\$skill"
        if (Test-Path $path) { $path }
    }
)

if ((Test-Path $workflowTarget) -and -not $Force) {
    throw "Workflow already exists: $workflowTarget. Re-run with -Force to overwrite."
}

if ($oldSkillPaths.Count -gt 0 -and -not $Force) {
    $nl = [Environment]::NewLine
    $list = ($oldSkillPaths | ForEach-Object { "  $_" }) -join $nl
    throw "Skill copies from an earlier install were found:$nl$list${nl}The workflow now installs the skills from the 115dkk-skills plugin. Re-run with -Force to delete these copies."
}

New-Item -ItemType Directory -Path $workflowTargetDir -Force | Out-Null
Copy-Item -LiteralPath $workflowSource -Destination $workflowTarget -Force

foreach ($path in $oldSkillPaths) {
    Remove-Item -LiteralPath $path -Recurse -Force
    Write-Host "Removed skill copy from an earlier install: $path"
}

Write-Host "Installed the audit workflow into $TargetRoot"
Write-Host "Next steps:"
Write-Host "  1. Commit .github/workflows/biweekly-audit.yml (and the removed .claude/skills copies, if any)"
Write-Host "  2. Add GitHub Actions secret CLAUDE_CODE_OAUTH_TOKEN"
Write-Host "  3. Set Actions workflow permissions to Read and write"
Write-Host "  4. To resolve audit issues, install the plugin in Claude Code:"
Write-Host "       /plugin marketplace add 115dkk/agent-skills"
Write-Host "       /plugin install 115dkk-skills@115dkk"
Write-Host "     then run /115dkk-skills:resolve-audit with the issue number"
