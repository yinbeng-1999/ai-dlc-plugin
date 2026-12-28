param(
    [string]$Root = '.',
    [string]$Work
)

$ErrorActionPreference = 'Stop'
$AidlcPhases = @('discover', 'plan', 'design', 'build', 'verify', 'review', 'close')
$AidlcGates = @('plan', 'review', 'close')

function Test-AidlcText($Value) {
    return $Value -is [string] -and -not [string]::IsNullOrWhiteSpace($Value)
}

function Get-AidlcPath([string]$Base, [string]$Path) {
    if ([System.IO.Path]::IsPathRooted($Path)) { return [System.IO.Path]::GetFullPath($Path) }
    return [System.IO.Path]::GetFullPath((Join-Path $Base $Path))
}

function Test-AidlcRelativePath($Path) {
    return (Test-AidlcText $Path) -and -not [System.IO.Path]::IsPathRooted($Path) -and $Path -notmatch '(^|[/\\])\.\.([/\\]|$)'
}

function Read-AidlcJson([string]$Path, $Problems) {
    try {
        $data = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($null -eq $data -or $data -is [array] -or $data -is [string]) { throw 'Expected a JSON object' }
        return $data
    } catch {
        $Problems.Add("Cannot read ${Path}: $($_.Exception.Message)")
        return $null
    }
}

function Test-AidlcProject($Project, [string]$Base, $Problems, $Warnings) {
    $repos = @{}
    if ($Project.schema_version -ne 1) { $Problems.Add('project: unsupported schema_version') }
    if (-not (Test-AidlcText $Project.name)) { $Warnings.Add('project: name is not set') }
    if (-not (Test-AidlcRelativePath $Project.records_dir)) { $Problems.Add('project: records_dir must be relative without ..') }
    if ($Project.repositories -isnot [array] -or $Project.repositories.Count -eq 0) {
        $Problems.Add('project: repositories must be a nonempty array')
    }
    foreach ($repo in $Project.repositories) {
        if (-not (Test-AidlcText $repo.id) -or -not (Test-AidlcText $repo.path)) {
            $Problems.Add('project: repository requires id and path')
            continue
        }
        if ($repos.ContainsKey($repo.id)) { $Problems.Add("project: duplicate repository $($repo.id)") }
        $path = Get-AidlcPath $Base $repo.path
        $repos[$repo.id] = $path
        if (-not (Test-Path -LiteralPath $path -PathType Container)) { $Warnings.Add("project: repository unavailable: $($repo.id)") }
    }
    if ($Project.checks -isnot [array]) { $Problems.Add('project: checks must be an array') }
    elseif ($Project.checks.Count -eq 0) { $Warnings.Add('project: no checks configured') }
    if ($Project.profiles -isnot [array]) { $Problems.Add('project: profiles must be an array') }
    else {
        foreach ($profile in $Project.profiles) {
            if (-not (Test-AidlcText $profile)) { $Problems.Add('project: invalid profile'); continue }
            if ($profile -notin @('web', 'backend', 'cli', 'library', 'data', 'mobile', 'docs')) {
                if (-not (Test-AidlcRelativePath $profile)) { $Problems.Add("project: invalid profile path: $profile") }
                elseif (-not (Test-Path -LiteralPath (Get-AidlcPath $Base $profile) -PathType Leaf)) {
                    $Warnings.Add("project: profile not found: $profile")
                }
            }
        }
    }
    if ($null -eq $Project.roles -or $Project.roles -isnot [System.Management.Automation.PSCustomObject]) {
        $Problems.Add('project: roles must be an object')
    }
    $names = @{}
    foreach ($check in $Project.checks) {
        if (-not (Test-AidlcText $check.name)) { $Problems.Add('project: check requires name') }
        elseif ($names.ContainsKey($check.name)) { $Problems.Add("project: duplicate check $($check.name)") }
        else { $names[$check.name] = $true }
        if (-not (Test-AidlcText $check.repo) -or -not $repos.ContainsKey($check.repo)) {
            $Problems.Add("project: unknown check repository: $($check.name)")
        } elseif (-not (Test-AidlcRelativePath $check.cwd)) {
            $Problems.Add("project: invalid check cwd: $($check.name)")
        } elseif (-not (Test-Path -LiteralPath (Get-AidlcPath $repos[$check.repo] $check.cwd) -PathType Container)) {
            $Warnings.Add("project: check directory unavailable: $($check.name)")
        }
        if ($check.argv -isnot [array]) { $Problems.Add("project: argv must be an array: $($check.name)") }
        elseif ($check.argv.Count -eq 0 -and -not (Test-AidlcText $check.manual)) {
            $Problems.Add("project: empty argv requires manual instructions: $($check.name)")
        } else {
            foreach ($arg in $check.argv) {
                if (-not (Test-AidlcText $arg)) { $Problems.Add("project: invalid argv entry: $($check.name)") }
            }
        }
        if ($check.required -isnot [bool]) { $Problems.Add("project: required must be boolean: $($check.name)") }
    }
    foreach ($gate in $AidlcGates) {
        if ($Project.approval_policy.$gate -notin @('required', 'when_needed', 'none')) {
            $Problems.Add("project: invalid approval_policy.$gate")
        }
    }
    if ($Project.exceptions -isnot [array]) { $Problems.Add('project: exceptions must be an array') }
    return $repos
}

function Test-AidlcState($State, $Project, $Repos, $Problems, $Warnings) {
    foreach ($field in @('id', 'title', 'source', 'plan', 'next_action')) {
        if (-not (Test-AidlcText $State.$field)) { $Problems.Add("state: missing $field") }
    }
    if ($State.schema_version -ne 1) { $Problems.Add('state: unsupported schema_version') }
    if ($State.tier -notin @('lite', 'standard', 'large', 'hotfix')) { $Problems.Add('state: invalid tier') }
    $position = [array]::IndexOf($AidlcPhases, [string]$State.phase)
    if ($State.phase -eq 'done') { $position = $AidlcPhases.Count }
    if ($position -lt 0 -or $State.status -notin @('active', 'blocked', 'done')) {
        $Problems.Add('state: invalid phase or status')
        return
    }
    if (($State.phase -eq 'done') -ne ($State.status -eq 'done')) { $Problems.Add('state: done phase and status must agree') }
    if ($State.repositories -isnot [array]) { $Problems.Add('state: repositories must be an array') }
    else {
        foreach ($repo in $State.repositories) {
            if (-not (Test-AidlcText $repo) -or -not $Repos.ContainsKey($repo)) { $Problems.Add("state: unknown repository $repo") }
        }
        if ($State.repositories.Count -eq 0) { $Warnings.Add('state: no repository IDs selected; project root assumed') }
    }
    for ($index = 0; $index -lt $AidlcPhases.Count; $index++) {
        $name = $AidlcPhases[$index]
        $entry = $State.phases.$name
        if ($null -eq $entry -or $entry.status -notin @('pending', 'in_progress', 'pass', 'skipped', 'blocked')) {
            $Problems.Add("state: invalid phase entry $name")
            continue
        }
        if ($entry.status -eq 'pass' -and -not (Test-AidlcText $entry.evidence)) { $Problems.Add("state: $name needs evidence") }
        if ($entry.status -eq 'pass' -and $name -in @('verify', 'review', 'close') -and
            (-not (Test-AidlcText $entry.revision) -or $entry.revision -ne $State.revision)) {
            $Problems.Add("state: $name evidence does not match current revision")
        }
        if ($entry.status -eq 'skipped' -and ($name -notin @('discover', 'design') -or -not (Test-AidlcText $entry.reason))) {
            $Problems.Add("state: $name cannot be skipped without an applicable reason")
        }
        if ($index -lt $position -and $entry.status -notin @('pass', 'skipped')) { $Problems.Add("state: $name is incomplete before $($State.phase)") }
        if ($index -gt $position -and $entry.status -ne 'pending') { $Problems.Add("state: $name must be pending after $($State.phase)") }
    }
    if ($position -ge 3 -and -not (Test-AidlcText $State.plan_revision)) { $Problems.Add('state: plan_revision required from build onward') }
    if ($position -ge 4 -and -not (Test-AidlcText $State.revision)) { $Problems.Add('state: revision required from verify onward') }
    if ($State.blockers -isnot [array]) { $Problems.Add('state: blockers must be an array') }
    else {
        foreach ($blocker in $State.blockers) {
            foreach ($field in @('id', 'reason', 'owner', 'next_action')) {
                if (-not (Test-AidlcText $blocker.$field)) { $Problems.Add("state: blocker missing $field") }
            }
        }
        if ($State.status -eq 'blocked' -and $State.blockers.Count -eq 0) { $Problems.Add('state: blocked work needs a blocker') }
        if ($State.status -eq 'done' -and $State.blockers.Count -gt 0) { $Problems.Add('state: done work cannot have open blockers') }
    }
    if ($State.required_gates -isnot [array]) { $Problems.Add('state: required_gates must be an array') }
    else {
        foreach ($gate in $State.required_gates) {
            if ($gate -notin $AidlcGates) { $Problems.Add("state: invalid required gate $gate") }
        }
    }
    if ($State.approvals -isnot [array]) { $Problems.Add('state: approvals must be an array') }
    foreach ($approval in $State.approvals) {
        if ($approval.gate -notin $AidlcGates -or $approval.decision -notin @('approved', 'changes_requested', 'waived')) {
            $Problems.Add('state: invalid approval decision or gate')
        }
        foreach ($field in @('actor', 'scope', 'revision')) {
            if (-not (Test-AidlcText $approval.$field)) { $Problems.Add("state: approval missing $field") }
        }
        if ([string]::IsNullOrWhiteSpace([string]$approval.date)) { $Problems.Add('state: approval missing date') }
        if ($approval.decision -eq 'waived' -and -not (Test-AidlcText $approval.reason)) { $Problems.Add('state: waiver requires reason') }
    }
    $reached = @{ plan = $position -ge 3; review = $position -ge 6; close = $position -eq 7 }
    foreach ($gate in $AidlcGates) {
        if ($reached[$gate] -and ($Project.approval_policy.$gate -eq 'required' -or $gate -in $State.required_gates)) {
            $revision = if ($gate -eq 'plan') { $State.plan_revision } else { $State.revision }
            $latest = $null
            foreach ($approval in $State.approvals) { if ($approval.gate -eq $gate) { $latest = $approval } }
            if ($null -eq $latest -or $latest.decision -ne 'approved' -or $latest.revision -ne $revision) {
                $Problems.Add("state: current $gate approval required")
            }
        }
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    $problems = [System.Collections.Generic.List[string]]::new()
    $warnings = [System.Collections.Generic.List[string]]::new()
    $base = [System.IO.Path]::GetFullPath($Root)
    $project = Read-AidlcJson (Join-Path $base '.aidlc/project.json') $problems
    if ($null -ne $project) {
        $repos = Test-AidlcProject $project $base $problems $warnings
        $paths = @()
        if (Test-AidlcText $Work) { $paths = @(Get-AidlcPath $base $Work) }
        elseif (Test-AidlcRelativePath $project.records_dir) {
            $records = Get-AidlcPath $base $project.records_dir
            if (Test-Path -LiteralPath $records -PathType Container) {
                $paths = @(Get-ChildItem -LiteralPath $records -Directory | ForEach-Object {
                    $candidate = Join-Path $_.FullName 'state.json'
                    if (Test-Path -LiteralPath $candidate -PathType Leaf) { $candidate }
                })
            }
        }
        foreach ($path in $paths) {
            $state = Read-AidlcJson $path $problems
            if ($null -ne $state) { Test-AidlcState $state $project $repos $problems $warnings }
        }
    }
    foreach ($warning in $warnings) { Write-Output "WARN $warning" }
    foreach ($problem in $problems) { Write-Output "ERROR $problem" }
    if ($problems.Count -gt 0) { exit 1 }
    Write-Output "OK ($($warnings.Count) warning(s))"
}
