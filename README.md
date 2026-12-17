# audit-script

Reusable Claude Code audit automation for GitHub repositories.

This repository packages:

- `.github/workflows/biweekly-audit.yml` - scheduled and manual architecture / tech debt audit workflow.
- `scripts/install-audit.ps1` and `scripts/install-audit.sh` - installers that copy the workflow into a target repository.

The skills themselves live in [115dkk/agent-skills](https://github.com/115dkk/agent-skills) as the `115dkk-skills` plugin: `improve-codebase-architecture` and `tech-debt-audit`, which the workflow runs, and `resolve-audit` and `tdd`, which you run afterwards. The workflow installs the plugin's latest version on every run, so a fix to a skill reaches every repository's next audit without reinstalling anything. Earlier versions of this repository copied the skills into each target repository instead; see [Upgrading](#upgrading-from-an-install-with-skill-copies).

## Install

From this repository:

```powershell
.\scripts\install-audit.ps1 -RepoPath E:\YourProject
```

or:

```bash
./scripts/install-audit.sh /path/to/your-project
```

Then commit the workflow in the target repository.

### Upgrading from an install with skill copies

If the target repository has `.claude/skills/improve-codebase-architecture`, `tech-debt-audit`, `resolve-audit` or `tdd` from an earlier install, the installer stops and lists them. Re-run it with `-Force` (PowerShell) or `FORCE=1` (bash): it overwrites the workflow and deletes those copies. Commit both changes. Until a repository is upgraded, its audits keep running the old copies.

## Required GitHub Settings

In the target repository:

1. Add `CLAUDE_CODE_OAUTH_TOKEN` under Settings > Secrets and variables > Actions, made with `claude setup-token` while signed in to a subscription account enrolled in Anthropic's Cyber Verification Program (CVP). The audit runs on `claude-mythos-5-2`, which opens only to CVP-covered accounts.
2. Set Settings > Actions > General > Workflow permissions to `Read and write permissions`.
3. Ensure Issues are enabled.

The workflow uses Claude Code subscription OAuth allocation. It unsets `ANTHROPIC_API_KEY` and `ANTHROPIC_AUTH_TOKEN` before running Claude so those credentials do not override `CLAUDE_CODE_OAUTH_TOKEN`.

## Audit Workflow

`Biweekly Audit` runs on the 1st and 15th of each month and can also be triggered manually.

The workflow:

1. Skips if no non-documentation code changed since the last `audit/*` tag.
2. Installs the `115dkk-skills` plugin from `115dkk/agent-skills` and records its version in the issue.
3. Places the previous `TECH_DEBT_AUDIT.md` in the repository root, taken from the artifact of the newest successful audit on the same branch, so the tech debt audit compares against it and keeps finding IDs stable. The architecture review reads it too and leaves it unchanged. A `TECH_DEBT_AUDIT.md` committed in the repository is used instead when it was committed after that audit ran.
4. Runs one Claude Code session that creates:
   - `ARCHITECTURE_AUDIT.md`
   - `TECH_DEBT_AUDIT.md`
   - `combined-audit-report.md`
   - `change-summary.txt`
   - `issue-body.md`
5. Creates a GitHub issue and posts each report file as chunked comments.
6. Uploads the same files as an Actions artifact.
7. Tags the commit with `audit/<timestamp>` only after a successful audit.

The change summary lists documents and agent instruction files (`CLAUDE.md`, `AGENTS.md`) as well as code, because the tech debt audit checks them against the code. Changes to those files alone still do not start an audit.

## Resolve Audit

After an audit issue is created, run `/115dkk-skills:resolve-audit` in a Claude Code session with the plugin installed, and give it the issue number:

```
/plugin marketplace add 115dkk/agent-skills
/plugin install 115dkk-skills@115dkk
```

The skill intentionally requires a classification confirmation step before code changes. It separates findings into:

- Category A: behavior changes, handled with TDD.
- Category B: pure refactors, gated by the existing test suite.
- Category C: config, type, dependency, or documentation work, gated by lint/compiler/dependency checks.

The resolve workflow is not scheduled automatically. That is deliberate: audit findings may require human prioritization before code modification.

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE) for details.

## Notes

- Jupyter notebooks are ignored by both the audit and resolve protocols.
- The workflow is designed for repositories that allow GitHub Actions to create issues and push tags.
- Large reports are posted as line-preserving issue comment chunks to avoid truncation and UTF-8 splitting problems.
