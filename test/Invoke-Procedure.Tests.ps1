#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='5.2.0' }

Describe Invoke-Procedure {

    BeforeDiscovery {
        # Load Az.Accounts first to avoid Azure assembly conflicts; it is optional for local backends.
        if ( Get-Module -ListAvailable Az.Accounts ) {
            Import-Module Az.Accounts -Global -ErrorAction Stop
        }
        Import-Module $PSScriptRoot/../publish/PsSqlClient/PsSqlClient.psd1 -Global -ErrorAction Stop
        Import-Module PsSqlTestServer -Global -ErrorAction Stop

        $TestSqlServerIsUnavailable = -Not ( Test-SqlTestBackend -ErrorAction Stop )

        if ( $TestSqlServerIsUnavailable ) {
            Write-Warning 'Skip SQL server integration tests.'
        }
    }

    Context IntegrationTests -Tag IntegrationTest -Skip:$TestSqlServerIsUnavailable {

        BeforeAll {
            $TestInstance = New-SqlTestInstance -ErrorAction Stop
            $Database = $TestInstance | New-SqlTestDatabase -Connected -ErrorAction Stop
        }

        AfterAll {
            if ( $Database ) {
                $Database | Remove-SqlTestDatabase -ErrorAction Continue
            }
            if ( $TestInstance ) {
                $TestInstance | Remove-SqlTestInstance -ErrorAction Continue
            }
        }

        It 'works with parameters' {
            # Act
            $result = Invoke-TSqlProcedure 'sp_executesql' @{ stmt = 'SELECT 1 AS Value' }

            # Assert
            $result.Value | Should -Be 1
        }
    }
}
