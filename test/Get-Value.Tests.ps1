#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='5.2.0' }

Describe Get-Value {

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

        It 'gets an integer value' {
            # Act
            $result = Get-TSqlValue 'SELECT CONVERT(INT, 1)'

            # Assert
            $result | Should -Be '1'
            $result | Should -BeOfType [int]
        }

        It 'gets a string value' {
            # Act
            $result = Get-TSqlValue 'SELECT ''test'''

            # Assert
            $result | Should -Be 'test'
            $result | Should -BeOfType [string]
        }
    }
}
