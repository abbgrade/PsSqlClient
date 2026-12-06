#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='5.2.0' }

Describe Disconnect-Instance {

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

        BeforeEach {
            $connectionParameters = @{
                ConnectionString = $Database.ConnectionString
                ErrorAction = 'Stop'
            }
            if ( $Database.Connection.AccessToken ) {
                $connectionParameters.SecureAccessToken = ConvertTo-SecureString `
                    -String $Database.Connection.AccessToken -AsPlainText -Force
            }
            $Connection = Connect-TSqlInstance @connectionParameters
        }

        AfterEach {
            try {
                if ( $Connection -and $Connection.State -eq 'Open' ) {
                    Disconnect-TSqlInstance -Connection $Connection
                }
            }
            finally {
                if ( $Connection ) {
                    $Connection.Dispose()
                }
            }
        }

        It 'disconnects a supplied connection' {
            # Act
            Disconnect-TSqlInstance -Connection $Connection

            # Assert
            $Connection.State | Should -Be Closed
        }

        It 'disconnects pipeline input' {
            # Act
            $Connection | Disconnect-TSqlInstance

            # Assert
            $Connection.State | Should -Be Closed
        }

        It 'disconnects the session connection when omitted' {
            # Act
            Disconnect-TSqlInstance

            # Assert
            $Connection.State | Should -Be Closed
        }

        It 'throws when disconnecting after the session connection is closed' {
            # Act
            Disconnect-TSqlInstance
            $disconnectAgain = { Disconnect-TSqlInstance }

            # Assert
            $disconnectAgain | Should -Throw
        }
    }
}
