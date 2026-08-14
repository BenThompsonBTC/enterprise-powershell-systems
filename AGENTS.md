# Enterprise PowerShell Systems - agent instructions

Applies to Claude Code and Codex. The shared global core arrives separately.
Do not assume the parent workspace guide is present in a session started here.

## Purpose and boundaries

This is a public portfolio of sanitized enterprise-style PowerShell systems.
Preserve the operational architecture and reviewer value, but never add real
workplace data, names, tickets, hostnames, domains, tenant or client IDs,
internal paths, credentials, or screenshots. Use fake demo data only.

Keep changes scoped to the requested system. Do not rewrite unrelated demos or
replace readable PowerShell with abstraction for its own sake.

## Verification

Each system has a `tests\Run-DemoCheck.ps1`. Run the check for every system you
change using:

```powershell
powershell -ExecutionPolicy Bypass -File .\path\to\tests\Run-DemoCheck.ps1
```

For a repo-wide change, run all seven commands listed in the root README under
Quick Verification. Before public work is pushed, also run:

```powershell
powershell -ExecutionPolicy Bypass -File ..\codex-home\scripts\Invoke-PrivacyScan.ps1 -Path .
```

## Repo-specific push authority

For this repo only, when Ben clearly asks for setup, GitHub, or portfolio work,
default to committing and pushing completed safe changes. First use the
`git-push` skill, run the privacy scan, summarize the files changed, and confirm
there are no secrets, private data, or workplace details. Otherwise, follow the
global ask-before-push rule.
