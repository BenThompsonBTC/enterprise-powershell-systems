$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$OutputRoot = Join-Path $ProjectRoot "output-test"

try {
    if (Test-Path -LiteralPath $OutputRoot) {
        Remove-Item -LiteralPath $OutputRoot -Recurse -Force
    }

    powershell -ExecutionPolicy Bypass -File (Join-Path $ProjectRoot "scripts\Invoke-O365MigrationSuiteDemo.ps1") `
        -OutputDirectory $OutputRoot

    $userWave = @(Import-Csv -LiteralPath (Join-Path $OutputRoot "01-user-migration-wave\user-migration-wave-plan.csv"))
    if (-not ($userWave.MigrationWaveAction -contains "AlreadyMigrated")) { throw "Expected already-migrated user rows" }
    if (-not ($userWave.MigrationWaveAction -contains "AddLicenseGroupBeforeMigration")) { throw "Expected user rows needing license-backed group work" }
    if (-not ($userWave.MigrationWaveAction -contains "CleanupLicenseBeforeNextWave")) { throw "Expected user rows needing duplicate license cleanup" }

    $dataGaps = @(Import-Csv -LiteralPath (Join-Path $OutputRoot "01-user-migration-wave\migration-data-gap-report.csv"))
    if ($dataGaps.Count -lt 1) { throw "Expected data gap review output" }

    $sharedReadiness = @(Import-Csv -LiteralPath (Join-Path $OutputRoot "03-shared-mailboxes\shared-mailbox-delegate-readiness.csv"))
    if ($sharedReadiness.Count -ne 3) { throw "Expected 3 shared mailbox readiness rows, found $($sharedReadiness.Count)" }
    if (-not ($sharedReadiness.DelegateReadinessStatus -contains "Passed")) { throw "Expected at least one shared mailbox to pass delegate checks" }
    if (-not ($sharedReadiness.DelegateReadinessStatus -contains "Blocked")) { throw "Expected at least one shared mailbox to have blocked delegate checks" }
    if (-not ($sharedReadiness.DelegateBlockReasons -match "not migrated")) { throw "Expected delegated user migration blocker" }
    if (-not ($sharedReadiness.NextReviewAction -contains "Delegate checks passed; continue mailbox readiness review")) { throw "Expected delegate checks to lead to further mailbox review" }
    $sharedDetail = @(Import-Csv -LiteralPath (Join-Path $OutputRoot "03-shared-mailboxes\shared-mailbox-permission-detail.csv"))
    if (@($sharedDetail | Where-Object { $_.DelegatePrerequisitesMet -eq "True" }).Count -ne 3) { throw "Expected 3 permission rows to pass delegate checks" }
    if (@($sharedDetail | Where-Object { $_.DelegatePrerequisitesMet -eq "False" }).Count -ne 3) { throw "Expected 3 permission rows to have delegate blockers" }

    $licenseReadiness = @(Import-Csv -LiteralPath (Join-Path $OutputRoot "02-license-groups\user-license-group-plan.csv"))
    if (-not ($licenseReadiness.LicenseReadinessStatus -contains "Ready")) { throw "Expected ready license rows" }
    if (-not ($licenseReadiness.LicenseReadinessStatus -contains "MissingRequiredLicenseGroup")) { throw "Expected missing license group rows" }
    if (-not ($licenseReadiness.LicenseReadinessStatus -contains "DuplicateLicensePath")) { throw "Expected duplicate license path row" }

    $duplicates = @(Import-Csv -LiteralPath (Join-Path $OutputRoot "02-license-groups\duplicate-license-review.csv"))
    if ($duplicates.Count -lt 1) { throw "Expected duplicate license review output" }

    $publicFolderPlan = @(Import-Csv -LiteralPath (Join-Path $OutputRoot "04-public-folders\public-folder-retirement-plan.csv"))
    if (-not ($publicFolderPlan.RecommendedDisposition -contains "ConvertToSharedMailbox")) { throw "Expected public folder conversion plan" }
    if (-not ($publicFolderPlan.CleanupStatus -contains "NeedsOwnerReview")) { throw "Expected owner review public folder row" }

    $repairPlan = @(Import-Csv -LiteralPath (Join-Path $OutputRoot "05-mailbox-repair\mailbox-issue-repair-plan.csv"))
    if (-not ($repairPlan.IssueType -contains "SoftDeletedMailbox")) { throw "Expected soft-deleted mailbox repair plan" }

    $summary = @(Import-Csv -LiteralPath (Join-Path $OutputRoot "migration-suite-summary.csv"))
    if (-not ($summary.Area -contains "SharedMailboxes")) { throw "Expected shared mailbox summary rows" }
    if (-not ($summary.Status -contains "DelegateChecksPassed")) { throw "Expected delegate-scoped pass status in suite summary" }
    if (-not ($summary.Status -contains "DelegateChecksBlocked")) { throw "Expected delegate-scoped blocked status in suite summary" }
    if (-not ($summary.Area -contains "MailboxIssues")) { throw "Expected mailbox issue summary rows" }

    foreach ($relativePath in @(
        "03-shared-mailboxes\shared-mailbox-delegate-readiness.csv",
        "03-shared-mailboxes\shared-mailbox-permission-detail.csv",
        "migration-suite-summary.csv"
    )) {
        $expected = Get-Content -LiteralPath (Join-Path $ProjectRoot "examples\sample-output\$relativePath")
        $actual = Get-Content -LiteralPath (Join-Path $OutputRoot $relativePath)
        if (@(Compare-Object $expected $actual).Count -ne 0) { throw "Sample output does not match generated report: $relativePath" }
    }

    foreach ($file in @(
        "01-user-migration-wave\user-migration-wave-plan.csv",
        "01-user-migration-wave\migration-data-gap-report.csv",
        "02-license-groups\user-license-group-plan.csv",
        "02-license-groups\duplicate-license-review.csv",
        "03-shared-mailboxes\shared-mailbox-permission-detail.csv",
        "03-shared-mailboxes\shared-mailbox-delegate-readiness.csv",
        "04-public-folders\public-folder-retirement-plan.csv",
        "05-mailbox-repair\mailbox-issue-repair-plan.csv",
        "migration-suite-summary.csv",
        "run-log.txt"
    )) {
        $path = Join-Path $OutputRoot $file
        if (-not (Test-Path -LiteralPath $path)) { throw "Expected output file missing: $file" }
    }

    Write-Output "Demo check passed."
}
finally {
    if (Test-Path -LiteralPath $OutputRoot) {
        Remove-Item -LiteralPath $OutputRoot -Recurse -Force
    }
}
