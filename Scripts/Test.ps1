$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
$temp=Join-Path ([IO.Path]::GetTempPath()) ("学习 test "+[guid]::NewGuid())
$prior=$env:CODEX_HOME
function Invoke-TestEntry($name,$fail=$false){
    $ErrorActionPreference="Continue"
    & "$root\$name.bat" /quiet
    if(($LASTEXITCODE -ne 0) -ne $fail){throw "Unexpected result: $name"}
}
try{
    foreach($initial in @($null,"[sandbox_workspace_write]`nnetwork_access = false`n","[sandbox_workspace_write]`nwritable_roots = [`n'D:/other',`n]`n")){
        $env:CODEX_HOME=Join-Path $temp ([guid]::NewGuid().ToString())
        [void][IO.Directory]::CreateDirectory($env:CODEX_HOME)
        $cfg="$env:CODEX_HOME\config.toml"
        $agent="$env:CODEX_HOME\AGENTS.md"
        $skill="$env:CODEX_HOME\skills\personal-learning\SKILL.md"
        if($initial){[IO.File]::WriteAllText($cfg,$initial)}
        [IO.File]::WriteAllText($agent,'keep')
        Invoke-TestEntry 安装
        Invoke-TestEntry 安装
        Invoke-TestEntry 更新
        if(![IO.File]::ReadAllText($cfg).Contains($root.Replace('\','/'))){throw 'Permission missing'}
        $s=[IO.File]::ReadAllText($skill)
        [IO.File]::WriteAllText($skill,'edited')
        Invoke-TestEntry 更新 $true 2>$null
        if([IO.File]::ReadAllText($skill) -ne 'edited'){throw 'Conflict overwritten'}
        [IO.File]::WriteAllText($skill,$s)
        Invoke-TestEntry 卸载
        if((Test-Path $skill) -or [IO.File]::ReadAllText($agent) -ne 'keep'){throw 'Restore failed'}
        if($initial){if([IO.File]::ReadAllText($cfg) -cne $initial){throw 'Config mismatch'}}
        elseif(Test-Path $cfg){throw 'Unexpected config'}
    }
    'Tests passed'
}finally{
    $env:CODEX_HOME=$prior
    if((Test-Path $temp) -and (Split-Path $temp) -eq [IO.Path]::GetTempPath().TrimEnd('\')){Remove-Item -LiteralPath $temp -Recurse -Force}
}