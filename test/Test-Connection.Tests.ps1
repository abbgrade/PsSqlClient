#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='5.2.0' }

Describe Test-Connection {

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

        It 'returns false for a closed connection' {
            # Arrange
            $closedConnection = [Microsoft.Data.SqlClient.SqlConnection]::new()

            try {
                # Act
                $result = Test-TsqlConnection -Connection $closedConnection

                # Assert
                $result | Should -BeFalse
            }
            finally {
                $closedConnection.Dispose()
            }
        }

        It 'returns true for an open connection to an online database' {
            # Act
            $result = Test-TsqlConnection -Connection $Database.Connection

            # Assert
            $result | Should -BeTrue
        }
    }
}
