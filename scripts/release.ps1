param([ValidateSet('v2','bad')][string]$Version='v2')
kubectl apply -f "$PSScriptRoot/../k8s/analysis.yaml"
if ($LASTEXITCODE -ne 0) {exit 1}
$patch=@{spec=@{template=@{spec=@{containers=@(@{name='app';image='lab13:local';imagePullPolicy='Never';env=@(@{name='VERSION';value=$Version});ports=@(@{containerPort=8080});readinessProbe=@{httpGet=@{path='/health';port=8080}}})}}}} | ConvertTo-Json -Depth 20 -Compress
$current = kubectl get rollout myapp -o json | ConvertFrom-Json
if ($LASTEXITCODE -ne 0) {exit 1}
# A repeated version after an abort needs a new pod template to start a fresh analysis.
if ($current.status.abort -and $current.spec.template.spec.containers[0].env.Where({$_.name -eq 'VERSION'}).value -eq $Version) {
    $retry = $patch | ConvertFrom-Json
    $retry.spec.template | Add-Member -NotePropertyName metadata -NotePropertyValue @{
        annotations = @{'lab13/retry' = [guid]::NewGuid().ToString()}
    }
    $patch = $retry | ConvertTo-Json -Depth 20 -Compress
}
$patch | Set-Content -Encoding ascii .release.json
kubectl patch rollout myapp --type merge --patch-file .release.json
if ($LASTEXITCODE -ne 0) {exit 1}
Remove-Item .release.json
Start-Sleep 5
for ($i=0;$i -lt 100;$i++) {
    $r=kubectl get rollout myapp -o json | ConvertFrom-Json
    $r.status | Select-Object phase,currentStepIndex,message | Format-List
    kubectl get analysisruns
    kubectl get ingress -o custom-columns='NAME:.metadata.name,WEIGHT:.metadata.annotations.nginx\.ingress\.kubernetes\.io/canary-weight'
    if ($r.status.phase -eq 'Healthy' -and $Version -eq 'v2') {exit 0}
    if ($r.status.phase -eq 'Degraded') {
        if ($Version -eq 'bad' -and $r.status.canary.currentStepAnalysisRunStatus.status -eq 'Failed') {exit 0}
        exit 1
    }
    Start-Sleep 5
}
exit 1
