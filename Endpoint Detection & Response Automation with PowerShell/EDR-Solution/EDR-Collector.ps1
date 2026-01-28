# EDR Endpoint Telemetry Collector 
param(
    [string]$ServerUrl = "http://localhost:8080/log",
    [int]$IntervalSeconds = 30
)

function Get-FullTelemetry {
    $Telemetry = [PSCustomObject]@{
        Timestamp     = Get-Date -Format "o"
        Hostname      = $env:COMPUTERNAME
        Username      = whoami
        OS            = (Get-CimInstance Win32_OperatingSystem).Caption
        PID           = $PID
        TelemetryType = "endpoint-full"
    }
    
    # PROCESSES (Top 50 by CPU/Memory)
    $TopProcesses = Get-Process | Sort-Object CPU, WorkingSet64 -Descending | Select-Object -First 50 | ForEach-Object {
        $pPath = try { $_.Path } catch { "N/A" }
        $pStartTime = try { $_.StartTime.ToString("o") } catch { "N/A" }

        [PSCustomObject]@{
            Name      = $_.ProcessName
            Id        = $_.Id
            CPU       = [math]::Round($_.CPU, 2)
            MemoryMB  = [math]::Round($_.WorkingSet64 / 1MB, 1)
            Path      = $pPath
            StartTime = $pStartTime
        }
    }
    $Telemetry | Add-Member -NotePropertyName Processes -NotePropertyValue $TopProcesses
    
    # NETWORK (Active connections)
    $NetConns = Get-NetTCPConnection | Where-Object { $_.State -in @('Established', 'TimeWait') } | ForEach-Object {
        [PSCustomObject]@{
            LocalAddress  = $_.LocalAddress
            LocalPort     = $_.LocalPort
            RemoteAddress = $_.RemoteAddress
            RemotePort    = $_.RemotePort
            State         = $_.State
            OwningProcess = $_.OwningProcess
            CreationTime  = $_.CreationTime.ToString("o")
        }
    }
    $Telemetry | Add-Member -NotePropertyName NetworkConnections -NotePropertyValue $NetConns
    
    # SERVICES (Critical services status)
    $Services = Get-Service | Where-Object { $_.Status -eq 'Running' -and $_.StartType -eq 'Automatic' } | ForEach-Object {
        [PSCustomObject]@{
            Name        = $_.Name
            DisplayName = $_.DisplayName
            Status      = $_.Status
        }
    }
    $Telemetry | Add-Member -NotePropertyName CriticalServices -NotePropertyValue $Services
    
    # SYSTEM METRICS
    $SystemInfo = [PSCustomObject]@{
        UptimeDays = [math]::Round(((Get-Date) - (gcim Win32_OperatingSystem).LastBootUpTime).TotalDays, 1)
        TotalRAMGB = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB, 1)
        CPULoad    = (Get-Counter '\Processor(_Total)\% Processor Time').CounterSamples.CookedValue
        DiskUsage  = (Get-CimInstance Win32_LogicalDisk | Where-Object DeviceID -eq 'C:' | Select-Object -ExpandProperty Size) / 1GB
    }
    $Telemetry | Add-Member -NotePropertyName SystemMetrics -NotePropertyValue $SystemInfo
    
    return $Telemetry
}

function Test-EDRAnomalies {
    param($Telemetry)
    $Alerts = @()
    
    # High CPU (>80%)
    $HighCPU = $Telemetry.Processes | Where-Object { $_.CPU -gt 80 }
    if ($HighCPU) {
        $Alerts += [PSCustomObject]@{ Type = "HighCPU"; Severity = "HIGH"; Processes = $HighCPU.Name; Count = $HighCPU.Count }
    }
    
    # Suspicious process count (>300)
    if ($Telemetry.Processes.Count -gt 300) {
        $Alerts += [PSCustomObject]@{ Type = "HighProcessCount"; Severity = "MEDIUM"; Count = $Telemetry.Processes.Count }
    }
    
    # High CPU Load (>90%)
    if ($Telemetry.SystemMetrics.CPULoad -gt 90) {
        $Alerts += [PSCustomObject]@{ Type = "HighSystemLoad"; Severity = "HIGH"; Load = $Telemetry.SystemMetrics.CPULoad }
    }
    
    # External connections check
    $ExternalConns = $Telemetry.NetworkConnections | Where-Object { $_.RemoteAddress -notlike "192.168.*" -and $_.RemoteAddress -notlike "10.*" -and $_.RemoteAddress -notlike "172.*" }
    if ($ExternalConns) {
        $Alerts += [PSCustomObject]@{ Type = "ExternalConnections"; Severity = "LOW"; Count = $ExternalConns.Count; IPs = @($ExternalConns.RemoteAddress | Select-Object -Unique) }
    }
    
    return $Alerts
}

function Send-ToEDR {
    param($Telemetry, $Alerts, $ServerUrl)
    
    if ($Alerts.Count -gt 0) {
        $Telemetry | Add-Member -NotePropertyName Alerts -NotePropertyValue $Alerts -Force
    }
    
    $Payload = $Telemetry | ConvertTo-Json -Depth 5 -Compress
    try {
        $Response = Invoke-RestMethod -Uri $ServerUrl -Method Post -Body $Payload -ContentType "application/json" -TimeoutSec 10
        Write-Host "$(Get-Date -Format 'HH:mm:ss') [INFO] $($Telemetry.Hostname) | Alerts: $($Alerts.Count) | Stored: $($Response.totalStored)" -ForegroundColor Green
    }
    catch {
        Write-Host "$(Get-Date -Format 'HH:mm:ss') [ERROR] Failed to send telemetry: $($_.Exception.Message)" -ForegroundColor Red
    }
}

# MAIN EXECUTION
Clear-Host
Write-Host "EDR Telemetry Collector v1.0" -ForegroundColor Cyan
Write-Host "Server: $ServerUrl" -ForegroundColor Yellow
Write-Host "Interval: ${IntervalSeconds}s`n" -ForegroundColor Yellow

while ($true) {
    try {
        $Telemetry = Get-FullTelemetry
        $Alerts = Test-EDRAnomalies -Telemetry $Telemetry
        Send-ToEDR -Telemetry $Telemetry -Alerts $Alerts -ServerUrl $ServerUrl
    }
    catch {
        Write-Host "$(Get-Date -Format 'HH:mm:ss') [ERROR] Global Loop Error: $($_.Exception.Message)" -ForegroundColor Red
    }
    
    Start-Sleep -Seconds $IntervalSeconds
}
