#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='5.2.0' }

Describe 'PsSqlClient' {

    BeforeDiscovery {
        $azAccountsAvailable = [bool] ( Get-Module -ListAvailable Az.Accounts )
    }

    BeforeAll {
        $Script:ManifestPath = Get-Item $PSScriptRoot\..\publish\PsSqlClient\PsSqlClient.psd1
    }

    It 'Has valid manifest' {
        Test-ModuleManifest -Path $Script:ManifestPath
    }

    Context UnitTests -Tag UnitTest {

        It 'imports the platform-specific SQL Client assembly in a fresh session' {
            # Arrange
            $manifest = $Script:ManifestPath.FullName.Replace("'", "''")
            $platform = if ( $IsWindows ) { 'win' } else { 'unix' }
            $expectedAssembly = Join-Path $Script:ManifestPath.DirectoryName "runtimes/$platform/lib/net8.0/Microsoft.Data.SqlClient.dll"
            $script = @"
`$ErrorActionPreference = 'Stop'
if ( -not `$IsWindows ) { `$env:PROCESSOR_ARCHITECTURE = '' }
Import-Module '$manifest' -ErrorAction Stop
`$connection = [Microsoft.Data.SqlClient.SqlConnection]::new()
`$connection.Dispose()
[Microsoft.Data.SqlClient.SqlConnection].Assembly.Location
"@
            $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($script))

            # Act
            $output = @( & (Get-Process -Id $PID).Path -NoProfile -EncodedCommand $encoded )

            # Assert
            $LASTEXITCODE | Should -Be 0
            $output | Should -Contain $expectedAssembly
        }

        It 'warns about importing Az.Accounts after PsSqlClient' -Skip:(-not $azAccountsAvailable) {
            # Arrange
            $manifest = $Script:ManifestPath.FullName.Replace("'", "''")
            $script = "Import-Module '$manifest' -ErrorAction Stop 3>&1 | ForEach-Object { `$_.ToString() }"
            $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($script))

            # Act
            $output = @( & (Get-Process -Id $PID).Path -NoProfile -EncodedCommand $encoded )

            # Assert
            $LASTEXITCODE | Should -Be 0
            $output -join "`n" | Should -Match 'import Az.Accounts before PsSqlClient in a new PowerShell session'
        }

        It 'does not warn about import order when Az.Accounts is loaded first' -Skip:(-not $azAccountsAvailable) {
            # Arrange
            $manifest = $Script:ManifestPath.FullName.Replace("'", "''")
            $script = "Import-Module Az.Accounts -ErrorAction Stop; Import-Module '$manifest' -ErrorAction Stop 3>&1 | ForEach-Object { `$_.ToString() }"
            $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($script))

            # Act
            $output = @( & (Get-Process -Id $PID).Path -NoProfile -EncodedCommand $encoded )

            # Assert
            $LASTEXITCODE | Should -Be 0
            $output -join "`n" | Should -Not -Match 'Az.Accounts is not loaded'
        }
    }

    Context 'Loaded Modules' {

        BeforeAll {
            $Script:PsSqlClientModule = Import-Module $Script:ManifestPath -PassThru
            $Script:PsSqlTestServerModule = Import-Module PsSqlTestServer -PassThru
        }

        It 'Has matching dependencies' {
            function Get-Library {

                [CmdletBinding()]
                param (
                    [Parameter(Mandatory, ValueFromPipeline)]
                    $Module
                )

                process {
                    $Module.ModuleBase | ForEach-Object {
                        $_ | Get-ChildItem -Filter *.dll | ForEach-Object {
                            [PSCustomObject]@{
                                Module  = $Module.Name
                                Name    = $PSItem.BaseName
                                Version = $PSItem.VersionInfo.FileVersion
                            }
                        }
                    }
                }
            }

            $dllFiles = Get-Module $Script:PsSqlClientModule, $Script:PsSqlTestServerModule | Get-Library
            $dllFiles | Group-Object Name | Where-Object {
                if ( ( $PSItem.Group | Select-Object -ExpandProperty Version -Unique ).Count -gt 1 ) {
                    $versions = $PSItem.Group | Group-Object Version | Sort-Object
                    Write-Warning "$( $PSItem.Name ) is used: $( $versions | ForEach-Object { "in $( $PSItem.Name ) by $( $PSItem.Group | Select-Object -ExpandProperty Module );" } )"
                }
            }
        }

        It 'supports re-import' {
            Import-Module $Script:ManifestPath
        }
    }
}
