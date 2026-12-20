param([ValidateSet('Install','Update','Uninstall')][string]$Action)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot
$dir=if($env:CODEX_HOME){[IO.Path]::GetFullPath($env:CODEX_HOME)}else{"$HOME\.codex"}
$utf=[Text.UTF8Encoding]::new($false,$true)
function Read-LocalFile($path){
    if([IO.File]::Exists($path)){return $utf.GetString([IO.File]::ReadAllBytes($path))}
}
function Write-LocalFile($path,$value){
    if($null -eq $value){[IO.File]::Delete($path);return}
    $parent=Split-Path $path
    [void][IO.Directory]::CreateDirectory($parent)
    $tmp=Join-Path $parent ([guid]::NewGuid().ToString())
    try{
        [IO.File]::WriteAllText($tmp,$value,$utf)
        if([IO.File]::Exists($path)){[IO.File]::Replace($tmp,$path,($tmp+'.bak'));[IO.File]::Delete($tmp+'.bak')}
        else{[IO.File]::Move($tmp,$path)}
    }finally{[IO.File]::Delete($tmp)}
}
function Expand-Template($name){
    $s=Read-LocalFile "$repo\Codex\$name"
    if(!$s){throw "Missing template $name"}
    $s.Replace("`r`n","`n").Replace('{{HOME}}',$dir.Replace('\','/')).Replace('{{REPO}}',$repo.Replace('\','/'))
}
function Remove-UniqueText([string]$text,[string]$part){
    if(!$part -or $text.IndexOf($part,[StringComparison]::Ordinal) -lt 0 -or
        $text.IndexOf($part,[StringComparison]::Ordinal) -ne $text.LastIndexOf($part,[StringComparison]::Ordinal)){
        throw 'Managed text changed or duplicated. No changes made.'
    }
    $text.Replace($part,'')
}
function Get-Grant([string]$text){
    # Only edit simple table syntax. Fail closed for ambiguous configurations.
    if($text -match '(?m)^[^#\r\n]*(?:"""|\x27{3})'){throw 'Multiline TOML strings require manual review'}
    $value='"'+$repo.Replace('\','/')+'"'
    $headers=[regex]::Matches($text,'(?m)^[ \t]*\[sandbox_workspace_write\][ \t]*(?:#.*)?\r?$')
    $pos=$text.Length
    $extra="`n[sandbox_workspace_write]`nwritable_roots = [$value]`n"
    if(!$headers.Count){
        if($text -match '(?m)^[ \t]*(?:\[+)?["\x27]?sandbox_workspace_write'){throw 'Unsupported sandbox syntax'}
    }else{
        if($headers.Count -ne 1){throw 'Duplicate sandbox table'}
        $pos=$headers[0].Index+$headers[0].Length
        $section=($text.Substring($pos) -split '(?m)^[ \t]*\[' ,2)[0]
        $key=[regex]::Match($section,'(?m)^[ \t]*writable_roots\s*=\s*\[')
        if($key.Success){
            $pos+=$key.Index+$key.Length
            $arr=[regex]::Match($text.Substring($pos),'(?s)^(?:\s|,|#[^\n]*|"(?:\\.|[^"\\])*"|\x27[^\x27]*\x27)*\]')
            if(!$arr.Success){throw 'Unsupported writable_roots array'}
            foreach($item in [regex]::Matches($arr.Value,'#[^\n]*|"(?:\\.|[^"\\])*"|\x27[^\x27]*\x27')){
                $v=$item.Value
                if($v.StartsWith('#')){continue}
                if($v.StartsWith('"')){$v=ConvertFrom-Json -InputObject $v}else{$v=$v.Trim("'")}
                if($v.Replace('/','\').TrimEnd('\') -eq $repo){return @($text,'')}
            }
            $extra="$value, "
        }else{
            if($section -match 'writable_roots'){throw 'Unsupported writable_roots syntax'}
            $extra="`nwritable_roots = [$value]"
        }
    }
    @($text.Insert($pos,$extra),$extra)
}
$paths=@("$dir\AGENTS.md","$dir\skills\personal-learning\SKILL.md","$dir\config.toml","$dir\personal-learning.json")
$old=@{}
foreach($p in $paths){$old[$p]=Read-LocalFile $p}
$a,$k,$t,$meta=$old[$paths[0]],$old[$paths[1]],$old[$paths[2]],$old[$paths[3]]
$remove=$Action -eq 'Uninstall'
if($meta){
    $m=ConvertFrom-Json -InputObject $meta
    if($m.repo -ne $repo -or $m.skill -cne $k){throw 'Different checkout or modified local skill'}
    $a=Remove-UniqueText $a $m.block
    if(!$a -and !$m.existing){$a=$null}
    if($m.added){
        $t=Remove-UniqueText $t $m.added
        if($m.added.Contains('[sandbox_workspace_write]') -and $t -cne $old[$paths[2]].Substring(0,$old[$paths[2]].Length-$m.added.Length)){
            throw 'New settings after managed table. Review config.toml first.'
        }
        if(!$t -and !$m.had_config){$t=$null}
    }
}else{
    if($remove){return}
    if($null -ne $k -or $a -match 'AICodeExperience begin'){throw 'Existing unmanaged files'}
}
if($remove){$new=@($a,$null,$t,$null)}
else{
    if(!(Test-Path -LiteralPath "$repo\INDEX.md") -or (Read-LocalFile "$dir\AGENTS.override.md")){throw 'Missing index or active AGENTS.override.md'}
    $block="<!-- AICodeExperience begin -->`n"+(Expand-Template 'AGENTS.md').Trim()+"`n<!-- AICodeExperience end -->`n"
    if($a){$block="`n`n"+$block}
    $skill=Expand-Template 'skills\personal-learning\SKILL.md'
    $config,$delta=Get-Grant $t
    $record=[ordered]@{repo=$repo;existing=($null -ne $a);block=$block;skill=$skill;added=$delta;had_config=($null -ne $t)}
    $new=@(([string]$a+$block),$skill,$config,($record | ConvertTo-Json))
}
$done=@()
try{
    for($i=0;$i -lt 4;$i++){
        $p=$paths[$i]
        if($old[$p] -ceq $new[$i]){continue}
        if((Read-LocalFile $p) -cne $old[$p]){throw 'Concurrent edit'}
        Write-LocalFile $p $new[$i]
        $done+=$p
        if((Read-LocalFile $p) -cne $new[$i]){throw 'Verification failed'}
    }
}catch{
    foreach($p in $done){Write-LocalFile $p $old[$p]}
    throw
}
Write-Host "$Action OK: $dir"