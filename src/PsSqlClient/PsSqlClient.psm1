$LoadedAssemblies = [System.AppDomain]::CurrentDomain.GetAssemblies()
$SqlClientPlatform = if ( $IsWindows ) { 'win' } else { 'unix' }

if ( -not ( Get-Module Az.Accounts ) -and ( Get-Module -ListAvailable Az.Accounts ) ) {
    Write-Warning 'Az.Accounts is not loaded. If you use it in this session, import Az.Accounts before PsSqlClient in a new PowerShell session to avoid Azure assembly conflicts.'
}

@(
    "$PSScriptRoot/Azure.Core.dll",
    "$PSScriptRoot/Azure.Identity.dll",
    "$PSScriptRoot/Microsoft.Identity.Client.dll",
    "$PSScriptRoot/Microsoft.SqlServer.Server.dll",
    "$PSScriptRoot/runtimes/$SqlClientPlatform/lib/net8.0/Microsoft.Data.SqlClient.dll"
    ) | ForEach-Object {
        [System.IO.FileInfo] $RequiredAssemblyPath = $_
        If ( -not $RequiredAssemblyPath.Exists ) {
            Write-Error "Build issue: '$RequiredAssemblyPath' does not exist."
        }
        $LoadedAssembly = $LoadedAssemblies | Where-Object Location -Like "*$( $RequiredAssemblyPath.Name )"

        if ( $LoadedAssembly ) {
            if ( $LoadedAssembly.Location -ne $RequiredAssemblyPath.FullName ) {
                Write-Warning "Assembly '$( $LoadedAssembly.GetName() )' already loaded from '$( $LoadedAssembly.Location )'. Skip adding defined dll."
            }
        }
        else {
            try {
                # Microsoft.Data.SqlClient.dll expects Data.SqlClient.SNI.dll in the same directory - copy Data.SqlClient.SNI.dll before adding SqlClient
                if ( $IsWindows -and $RequiredAssemblyPath.Name -eq 'Microsoft.Data.SqlClient.dll' )
                {
                    $Architecture = [System.Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture
                    $Runtime = switch ($Architecture)
                    {
                        X64 { 'win-x64' }
                        X86 { 'win-x86' }
                        Arm { 'win-arm' }
                        Arm64 { 'win-arm64' }
                        default { throw "Processor architecture $Architecture is not supported" }
                    }
                    if ( $Runtime ) {
                        $NativeDllTargetDirectory = "$PSScriptRoot/runtimes/win/lib/net8.0"
                        if ( -Not ( Test-Path "$NativeDllTargetDirectory/Microsoft.Data.SqlClient.SNI.dll" ) ) {
                            Copy-Item "$PSScriptRoot/runtimes/$Runtime/native/Microsoft.Data.SqlClient.SNI.dll" -Destination $NativeDllTargetDirectory
                        }
                    }
                }

                Add-Type -Path $RequiredAssemblyPath
            }
            catch [System.IO.FileLoadException] {
                Write-Error "$( $_.Exception ) while adding assembly '$( $RequiredAssemblyPath.Name )'"
            }
        }
    }
