param([int]$Seconds=300)
$end=(Get-Date).AddSeconds($Seconds)
while ((Get-Date) -lt $end) {
    $counts=@{}
    1..100 | ForEach-Object {
        $raw=curl.exe -s --max-time 2 "http://localhost:18013/?user=$_&buy=1"
        try { $v=($raw | ConvertFrom-Json).version; if (!$v) {$v='error'} } catch {$v='error'}
        $counts[$v]=1+[int]$counts[$v]
    }
    $counts | ConvertTo-Json -Compress
}
