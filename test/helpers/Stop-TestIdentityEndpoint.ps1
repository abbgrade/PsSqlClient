<#
.SYNOPSIS
Restores the process environment and stops a local identity endpoint.

.DESCRIPTION
Restores the variables saved by Start-TestIdentityEndpoint and removes its background job.
#>
function Stop-TestIdentityEndpoint {
    param(
        # The endpoint fixture returned by Start-TestIdentityEndpoint.
        [Parameter(Mandatory)]
        [pscustomobject] $Endpoint
    )

    foreach ( $name in $Endpoint.EnvironmentNames ) {
        [Environment]::SetEnvironmentVariable($name, $Endpoint.OriginalEnvironment[$name], 'Process')
    }
    try {
        if ( $Endpoint.Ready -and $Endpoint.Job.State -eq 'Running' ) {
            Invoke-WebRequest -Uri "http://127.0.0.1:$($Endpoint.Port)/stop" -TimeoutSec 5 -ErrorAction Stop | Out-Null
        }
    }
    finally {
        if ( $Endpoint.Job ) {
            $Endpoint.Job | Wait-Job -Timeout 5 | Out-Null
            $Endpoint.Job | Remove-Job -Force
        }
    }
}
