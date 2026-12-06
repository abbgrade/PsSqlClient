<#
.SYNOPSIS
Starts a local identity endpoint for token acquisition tests.

.DESCRIPTION
Starts a local HTTP endpoint and configures process environment variables for managed identity.
#>
function Start-TestIdentityEndpoint {
    $endpoint = [pscustomobject]@{
        Port = $null
        Job = $null
        Ready = $false
        EnvironmentNames = @(
            'IDENTITY_ENDPOINT', 'IDENTITY_HEADER', 'AZURE_CLIENT_ID', 'AZURE_TENANT_ID',
            'AZURE_CLIENT_SECRET', 'AZURE_FEDERATED_TOKEN_FILE', 'AZURE_TOKEN_CREDENTIALS'
        )
        OriginalEnvironment = @{}
    }

    foreach ( $name in $endpoint.EnvironmentNames ) {
        $endpoint.OriginalEnvironment[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
    }

    try {
        $serverScript = {
            param ( $Port )
            $listener = [System.Net.HttpListener]::new()
            $listener.Prefixes.Add("http://127.0.0.1:$Port/")
            try {
                $listener.Start()
            }
            catch [System.Net.HttpListenerException] {
                $listener.Close()
                # Address-in-use and sharing-violation codes vary by platform.
                if ( $_.Exception.ErrorCode -in @(32, 48, 98, 183, 10048) ) {
                    Write-Output 'PortInUse'
                    return
                }
                throw
            }
            Write-Output 'Ready'
            try {
                while ( $listener.IsListening ) {
                    $request = $listener.GetContext()
                    if ( $request.Request.Url.AbsolutePath -eq '/stop' ) {
                        $request.Response.Close()
                        break
                    }
                    $body = '{"access_token":"test-token","expires_in":3600,"token_type":"Bearer","resource":"https://database.windows.net"}'
                    $bytes = [System.Text.Encoding]::UTF8.GetBytes($body)
                    $request.Response.ContentType = 'application/json'
                    $request.Response.ContentLength64 = $bytes.Length
                    $request.Response.OutputStream.Write($bytes, 0, $bytes.Length)
                    $request.Response.Close()
                    Write-Output 'TokenRequest'
                }
            }
            finally {
                $listener.Stop()
            }
        }

        for ( $portAttempt = 0; $portAttempt -lt 5; $portAttempt++ ) {
            $endpoint.Port = Get-FreeTcpPort
            $endpoint.Job = Start-Job -ArgumentList $endpoint.Port -ScriptBlock $serverScript
            $portInUse = $false

            for ( $attempt = 0; $attempt -lt 100; $attempt++ ) {
                $jobOutput = @( Receive-Job $endpoint.Job -ErrorAction Stop )
                if ( $jobOutput -contains 'Ready' ) {
                    $endpoint.Ready = $true
                    break
                }
                if ( $jobOutput -contains 'PortInUse' ) {
                    $portInUse = $true
                    break
                }
                if ( $endpoint.Job.State -in @('Failed', 'Stopped', 'Completed') ) {
                    throw "The local identity endpoint job ended without becoming ready: $($endpoint.Job.State)."
                }
                Start-Sleep -Milliseconds 100
            }
            if ( $endpoint.Ready ) {
                break
            }
            if ( -not $portInUse ) {
                throw 'The local identity endpoint did not start.'
            }

            Write-Verbose "Identity endpoint port $($endpoint.Port) is in use; retrying."
            $endpoint.Job | Remove-Job -Force
            $endpoint.Job = $null
        }
        if ( -not $endpoint.Ready ) {
            throw 'The local identity endpoint could not bind a free port after five attempts.'
        }

        foreach ( $name in $endpoint.EnvironmentNames ) {
            [Environment]::SetEnvironmentVariable($name, $null, 'Process')
        }
        [Environment]::SetEnvironmentVariable(
            'IDENTITY_ENDPOINT',
            "http://127.0.0.1:$($endpoint.Port)/token",
            'Process'
        )
        [Environment]::SetEnvironmentVariable('IDENTITY_HEADER', 'test', 'Process')
        return $endpoint
    }
    catch {
        Stop-TestIdentityEndpoint -Endpoint $endpoint
        throw
    }
}
