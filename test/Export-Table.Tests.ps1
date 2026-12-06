#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='5.2.0' }

Describe Export-Table {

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

        Context TestInstance {

            BeforeAll {
                $TestInstance = New-SqlTestInstance -ErrorAction Stop
                $Database = $TestInstance | New-SqlTestDatabase -Connected -ErrorAction Stop
                $Connection = $Database.Connection
            }

            AfterAll {
                if ( $Database ) {
                    $Database | Remove-SqlTestDatabase -ErrorAction Continue
                }
                if ( $TestInstance ) {
                    $TestInstance | Remove-SqlTestInstance -ErrorAction Continue
                }
            }

            Context Table {

                BeforeAll {
                    Invoke-TSqlCommand `
                        'CREATE TABLE #test (Id INT IDENTITY, Name NVARCHAR(MAX) NOT NULL)' `
                        -Connection $Connection `
                        -ErrorAction Stop
                }

                BeforeEach {
                    Invoke-TSqlCommand 'TRUNCATE TABLE #test' -Connection $Connection -ErrorAction Stop
                }

                It 'inserts rows into the table' {
                    # Arrange
                    $rows = @(
                        [PSCustomObject] @{ Id = 1; Name = 'Iron Maiden' }
                        [PSCustomObject] @{ Id = 2; Name = 'Killers' }
                        [PSCustomObject] @{ Id = 3; Name = 'The Number of the Beast' }
                    )

                    # Act
                    $rows | Export-TSqlTable -Table '#test' -Connection $Connection -ErrorAction Stop

                    # Assert
                    $count = Get-TSqlValue 'SELECT COUNT(*) FROM #test' -Connection $Connection
                    $count | Should -Be 3
                }

                It 'rejects nulls for non-nullable columns' {
                    # Arrange
                    $rows = @(
                        [PSCustomObject] @{ Id = 4; Name = $null }
                    )

                    # Act
                    $action = {
                        $rows | Export-TSqlTable -Table '#test' -Connection $Connection -ErrorAction Stop
                    }

                    # Assert
                    $action | Should -Throw "Column 'Name' does not allow DBNull.Value."
                }

                It 'rejects nulls for non-nullable columns when keeping nulls' {
                    # Arrange
                    $rows = @(
                        [PSCustomObject] @{ Id = 4; Name = $null }
                    )

                    # Act
                    $action = {
                        $rows | Export-TSqlTable -Table '#test' -KeepNulls -Connection $Connection -ErrorAction Stop
                    }

                    # Assert
                    $action | Should -Throw "Column 'Name' does not allow DBNull.Value."
                }

                It 'preserves identity values when keeping identity' {
                    # Arrange
                    $rows = @(
                        [PSCustomObject] @{ Id = 666; Name = 'The Number of the Beast' }
                    )

                    # Act
                    $rows | Export-TSqlTable -Table '#test' -KeepIdentity -Connection $Connection -ErrorAction Stop

                    # Assert
                    $result = Invoke-TSqlCommand 'SELECT * FROM #test WHERE Id = 666' -Connection $Connection
                    $result.Name | Should -Be 'The Number of the Beast'
                }
            }

            Context TableWithGuid {

                BeforeAll {
                    Invoke-TSqlCommand `
                        'CREATE TABLE #test2 (Id UNIQUEIDENTIFIER NOT NULL, Name NVARCHAR(MAX) NOT NULL)' `
                        -Connection $Connection `
                        -ErrorAction Stop
                }

                BeforeEach {
                    Invoke-TSqlCommand 'TRUNCATE TABLE #test2' -Connection $Connection -ErrorAction Stop
                }

                It 'inserts rows with GUID values' {
                    # Arrange
                    $rows = @(
                        [PSCustomObject] @{ Id = New-Guid; Name = 'Lorem' }
                        [PSCustomObject] @{ Id = New-Guid; Name = 'Ipsum' }
                    )

                    # Act
                    $rows | Export-TSqlTable -Table '#test2' -Connection $Connection -ErrorAction Stop

                    # Assert
                    $count = Get-TSqlValue 'SELECT COUNT(*) FROM #test2' -Connection $Connection
                    $count | Should -Be 2
                }
            }
        }
    }
}
