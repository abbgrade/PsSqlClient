#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='5.2.0' }

Describe Invoke-Command {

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

        It 'selects data' {
            # Act
            $result = Invoke-TSqlCommand 'SELECT CONVERT(INT, 1) AS a, 2 AS b UNION SELECT 3, NULL ORDER BY a'

            # Assert
            $result[0].a | Should -Be '1'
            $result[0].a | Should -BeOfType [int]
            $result[0].b | Should -Be '2'
            $result[1].a | Should -Be '3'
            $result[1].b | Should -Be $null
        }

        It 'selects data set' {
            # Act
            $result = Invoke-TSqlCommand 'SELECT 1 AS a, 2 AS b; print ''test''; SELECT 3 AS c, 4 AS d'

            # Assert
            $result[0].a | Should -Be '1'
            $result[0].b | Should -Be '2'
            $result[1].c | Should -Be '3'
            $result[1].d | Should -Be '4'
        }

        It 'works with parameters' {
            # Act
            $result = Invoke-TSqlCommand 'SELECT @a AS a, @b AS b' -Parameter @{ a = 1; b = 2 }

            # Assert
            $result[0].a | Should -Be 1
            $result[0].b | Should -Be 2
        }

        It 'works with ddl' {
            # Act
            Invoke-TSqlCommand 'CREATE TABLE #test (Id INT NULL)' -InformationAction Continue
            Invoke-TSqlCommand 'INSERT INTO #test (Id) VALUES (@Id)' -Parameter @{ Id = 5 } -InformationAction Continue
            $result = Invoke-TSqlCommand 'SELECT * FROM #test' -InformationAction Continue

            # Assert
            $result[0].Id | Should -Be 5
        }

        It 'returns prints' {
            # Act
            Invoke-TSqlCommand 'PRINT ''test''' -InformationVariable output

            # Assert
            $output | Should -Be 'test'
        }

        It 'throws on SQL error' {
            # Act
            $action = { Invoke-TSqlCommand 'SELECT 1 / 0' }

            # Assert
            $action | Should -Throw
        }

        It 'throws on timeout' {
            # Act
            $action = { Invoke-TSqlCommand 'WAITFOR DELAY ''00:01''' -Timeout 1 }

            # Assert
            $action | Should -Throw
        }
    }
}
