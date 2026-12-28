$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$checker = Join-Path $root 'plugins/ai-dlc/skills/aidlc-health/scripts/check.ps1'
. $checker

function Assert-AidlcTest([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
}

$project = Get-Content (Join-Path $root 'plugins/ai-dlc/skills/aidlc-setup/references/project-template.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$project.name = 'Test project'
$project.approval_policy.plan = 'required'
$state = Get-Content (Join-Path $root 'plugins/ai-dlc/skills/aidlc-flow/references/work-state-template.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$state.id = 'work-001'
$state.title = 'Example'
$state.source = 'Issue 1'
$state.next_action = 'Implement T-1'
$state.phase = 'build'
$state.plan_revision = 'plan-v1'
$state.repositories = @('main')
$state.phases.discover.status = 'skipped'
$state.phases.discover.reason = 'Scope captured in plan'
$state.phases.plan.status = 'pass'
$state.phases.plan.evidence = 'plan.md'
$state.phases.design.status = 'skipped'
$state.phases.design.reason = 'No design changes'
$state.approvals = @(@{ gate = 'plan'; decision = 'approved'; actor = 'Owner'; date = '2026-01-01'; scope = 'work-001'; revision = 'plan-v1' })

$problems = [System.Collections.Generic.List[string]]::new()
$warnings = [System.Collections.Generic.List[string]]::new()
$repos = Test-AidlcProject $project $root $problems $warnings
Test-AidlcState $state $project $repos $problems $warnings
Assert-AidlcTest ($problems.Count -eq 0) "Valid state rejected: $($problems -join ', ')"

$state.plan_revision = 'plan-v2'
Test-AidlcState $state $project $repos $problems $warnings
Assert-AidlcTest ($problems -contains 'state: current plan approval required') 'Stale approval was accepted'
$problems.Clear()
$state.plan_revision = 'plan-v1'
$state.phases.verify.status = 'pass'
Test-AidlcState $state $project $repos $problems $warnings
Assert-AidlcTest ($problems.Count -gt 0) 'Out-of-order phase was accepted'
$problems.Clear()
$state.phases.verify.status = 'pending'
$state.phases.plan.evidence = ''
Test-AidlcState $state $project $repos $problems $warnings
Assert-AidlcTest ($problems -contains 'state: plan needs evidence') 'Missing evidence was accepted'
$problems.Clear()
$state.phases.plan.evidence = 'plan.md'
$state.status = 'blocked'
Test-AidlcState $state $project $repos $problems $warnings
Assert-AidlcTest ($problems -contains 'state: blocked work needs a blocker') 'Missing blocker was accepted'
$problems.Clear()
$state.status = 'active'

$state.phase = 'close'
$state.revision = 'candidate-v1'
foreach ($phase in @('build', 'verify', 'review')) {
    $state.phases.$phase.status = 'pass'
    $state.phases.$phase.evidence = "$phase.md"
}
$state.phases.verify.revision = 'candidate-v1'
$state.phases.review.revision = 'candidate-v1'
$state.required_gates = @('review')
$state.approvals += @{ gate = 'review'; decision = 'approved'; actor = 'Reviewer'; date = '2026-01-01'; scope = 'work-001'; revision = 'old-candidate' }
Test-AidlcState $state $project $repos $problems $warnings
Assert-AidlcTest ($problems -contains 'state: current review approval required') 'Stale review was accepted'
$problems.Clear()
$state.approvals[-1].revision = 'candidate-v1'
Test-AidlcState $state $project $repos $problems $warnings
Assert-AidlcTest ($problems.Count -eq 0) "Valid review rejected: $($problems -join ', ')"
$state.revision = 'candidate-v2'
Test-AidlcState $state $project $repos $problems $warnings
Assert-AidlcTest ($problems -contains 'state: verify evidence does not match current revision') 'Stale verification was accepted'
$problems.Clear()
$state.phase = 'build'
$state.revision = ''
$state.required_gates = @()
$state.approvals = @($state.approvals[0])
foreach ($phase in @('build', 'verify', 'review')) {
    $state.phases.$phase.status = 'pending'
    $state.phases.$phase.evidence = ''
}

$tempParent = [System.IO.Path]::GetTempPath()
$temp = Join-Path $tempParent ("aidlc-test-" + [guid]::NewGuid().ToString('N'))
try {
    New-Item -ItemType Directory -Path (Join-Path $temp '.aidlc'), (Join-Path $temp 'docs/aidlc/work-001') -Force | Out-Null
    $project | ConvertTo-Json -Depth 12 | Set-Content (Join-Path $temp '.aidlc/project.json') -Encoding UTF8
    $state | ConvertTo-Json -Depth 12 | Set-Content (Join-Path $temp 'docs/aidlc/work-001/state.json') -Encoding UTF8
    $output = & $checker -Root $temp
    Assert-AidlcTest ($LASTEXITCODE -ne 1 -and ($output -join ' ') -match 'OK') "CLI failed: $output"
    $state.phase = 'verify'
    $state | ConvertTo-Json -Depth 12 | Set-Content (Join-Path $temp 'docs/aidlc/work-001/state.json') -Encoding UTF8
    $output = & $checker -Root $temp
    Assert-AidlcTest ($LASTEXITCODE -eq 1 -and ($output -join ' ') -match 'ERROR') 'CLI accepted invalid state'
} finally {
    $resolved = [System.IO.Path]::GetFullPath($temp)
    $parent = [System.IO.Path]::GetDirectoryName($resolved)
    if ($parent -eq $tempParent.TrimEnd([System.IO.Path]::DirectorySeparatorChar) -and
        [System.IO.Path]::GetFileName($resolved) -match '^aidlc-test-[0-9a-f]{32}$' -and
        (Test-Path -LiteralPath $resolved)) {
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
Write-Output 'AI-DLC health tests passed.'
