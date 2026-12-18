$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$configPath = Join-Path $repoRoot '.agents\skills.json'
$skillRoot = Join-Path $repoRoot '.agents\z-skills\skills'
$sharedRoot = Join-Path $repoRoot '.agents\z-skills'
$expectedSkills = @('z-init', 'z-spec', 'z-execute', 'z-debug', 'z-explore', 'z-deploy')
$expectedKnowledge = @('common', 'spring-cloud', 'mysql', 'redis', 'vue3-web', 'docker', 'sre')

if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
    throw '.agents/skills.json does not exist.'
}

$config = [System.IO.File]::ReadAllText($configPath, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
$entry = @(@($config.entries) | Where-Object { $_.path -eq '.agents/z-skills/skills' })
if ($entry.Count -ne 1) {
    throw '.agents/skills.json must contain exactly one OPC z-skills entry.'
}

$configuredSkills = @($entry[0].include_only | Sort-Object)
$expectedSorted = @($expectedSkills | Sort-Object)
if (($configuredSkills -join ',') -ne ($expectedSorted -join ',')) {
    throw "Configured skills do not match expected skills: $($expectedSkills -join ', ')."
}

foreach ($skillName in $expectedSkills) {
    $skillDir = Join-Path $skillRoot $skillName
    $skillFile = Join-Path $skillDir 'SKILL.md'
    $openAiFile = Join-Path $skillDir 'agents\openai.yaml'

    if (-not (Test-Path -LiteralPath $skillFile -PathType Leaf)) {
        throw "$skillName is missing SKILL.md."
    }
    if (-not (Test-Path -LiteralPath $openAiFile -PathType Leaf)) {
        throw "$skillName is missing agents/openai.yaml."
    }

    $skillContent = [System.IO.File]::ReadAllText($skillFile, [System.Text.Encoding]::UTF8)
    $frontmatter = [regex]::Match($skillContent, '\A---\r?\n(?<yaml>.*?)\r?\n---', 'Singleline')
    if (-not $frontmatter.Success) {
        throw "$skillName has invalid YAML frontmatter boundaries."
    }
    if ($frontmatter.Groups['yaml'].Value -notmatch "(?m)^name:\s*$([regex]::Escape($skillName))\s*$" ) {
        throw "$skillName frontmatter name does not match its directory."
    }
    if ($frontmatter.Groups['yaml'].Value -notmatch '(?m)^description:\s*\S+') {
        throw "$skillName frontmatter is missing a description."
    }
    if ($skillContent -match '(?m)^\s*\[TODO:[^\]]*\]\s*$') {
        throw "$skillName contains an unfinished TODO placeholder."
    }

    $openAiContent = [System.IO.File]::ReadAllText($openAiFile, [System.Text.Encoding]::UTF8)
    if ($openAiContent -notmatch [regex]::Escape("`$$skillName")) {
        throw "$skillName openai.yaml default prompt must mention `$$skillName."
    }
}

foreach ($sharedFile in @('conventions\habits.md', 'conventions\mechanism-gate.md', 'conventions\model-routing.md', 'knowledge\dev\INDEX.md')) {
    if (-not (Test-Path -LiteralPath (Join-Path $sharedRoot $sharedFile) -PathType Leaf)) {
        throw "Missing shared z-skills file: $sharedFile."
    }
}

$actualKnowledge = @(Get-ChildItem -LiteralPath (Join-Path $sharedRoot 'knowledge\dev') -Directory | Select-Object -ExpandProperty Name | Sort-Object)
$expectedKnowledgeSorted = @($expectedKnowledge | Sort-Object)
if (($actualKnowledge -join ',') -ne ($expectedKnowledgeSorted -join ',')) {
    throw "Knowledge directories do not match OPC scope: $($expectedKnowledge -join ', ')."
}

$instructionFiles = Get-ChildItem -LiteralPath $sharedRoot -Recurse -File -Include '*.md', '*.yaml'
$instructionText = ($instructionFiles | ForEach-Object { [System.IO.File]::ReadAllText($_.FullName, [System.Text.Encoding]::UTF8) }) -join "`n"
if ($instructionText -match 'GPT-6|Opus 5\.5|Sonnet 5\.5|Gemini 4|Antigravity|claude-opus|claude-sonnet') {
    throw 'z-skills contains a hard-coded unavailable model or host route.'
}

Write-Host 'OPC z-skills verification passed.'
