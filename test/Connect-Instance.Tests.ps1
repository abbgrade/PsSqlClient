#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='5.2.0' }

<#
These tests cover parameter validation, pipeline behavior against local fixtures,
and connections to real LocalDB, Docker, and Azure SQL backends. Backend contexts
check prerequisites during discovery; Docker and Azure tests provision resources.
Use the backend tags to select tests, and exclude Interactive for unattended runs.
#>
Describe Connect-Instance {

    BeforeDiscovery {
        # Az.Accounts must load before PsSqlClient to avoid Azure assembly conflicts.
        if ( Get-Module -ListAvailable Az.Accounts ) {
            Import-Module Az.Accounts -ErrorAction Stop
        }
        Import-Module $PSScriptRoot/../publish/PsSqlClient/PsSqlClient.psd1 -ErrorAction Stop
        Import-Module PsSqlTestServer -ErrorAction Stop
    }

    BeforeAll {
        $VerbosePreference = 'Continue'
    }

    Context UnitTests -Tag UnitTest {

        It 'rejects incomplete username and password pairs' {
            # Arrange
            $password = ConvertTo-SecureString 'test-password' -AsPlainText -Force

            # Assert
            { Connect-TSqlInstance -DataSource 'unused' -UserId 'example' -ErrorAction Stop } |
            Should -Throw '*UserId and Password must be supplied together*'
            { Connect-TSqlInstance -DataSource 'unused' -Password $password -ErrorAction Stop } |
            Should -Throw '*UserId and Password must be supplied together*'
        }

        It 'rejects incompatible or empty secure access tokens' {
            # Arrange
            $token = ConvertTo-SecureString 'test-token' -AsPlainText -Force
            $whitespace = ConvertTo-SecureString ' ' -AsPlainText -Force

            # Assert
            { Connect-TSqlInstance -DataSource 'unused' -InitialCatalog 'test' -SecureAccessToken $token -AccessToken 'test-token' -ErrorAction Stop } |
            Should -Throw -ExceptionType ([System.Management.Automation.ParameterBindingException])
            { Connect-TSqlInstance -DataSource 'unused' -InitialCatalog 'test' -SecureAccessToken $token -AcquireToken -ErrorAction Stop } |
            Should -Throw -ExceptionType ([System.Management.Automation.ParameterBindingException])
            { Connect-TSqlInstance -DataSource 'unused' -InitialCatalog 'test' -SecureAccessToken $whitespace -ErrorAction Stop } |
            Should -Throw '*SecureAccessToken must not be empty or whitespace*'
        }

        It 'warns about the access token parameter with a connection string' {
            # Act
            $action = { Connect-TSqlInstance -ConnectionString 'Data Source=unused' -AccessToken 'test-token' -WarningAction Stop }

            # Assert
            $action | Should -Throw '*AccessToken*deprecated*SecureAccessToken*'
        }
    }

    Context IntegrationTests -Tag IntegrationTest {

        BeforeAll {
            . (Join-Path $PSScriptRoot 'helpers\Get-FreeTcpPort.ps1')
            . (Join-Path $PSScriptRoot 'helpers\New-TestClosedPort.ps1')
            . (Join-Path $PSScriptRoot 'helpers\ConvertTo-ConnectInstanceOutput.ps1')
            . (Join-Path $PSScriptRoot 'helpers\Stop-TestIdentityEndpoint.ps1')
            . (Join-Path $PSScriptRoot 'helpers\Start-TestIdentityEndpoint.ps1')
        }

        <#
        The pipeline credential and access-token tests reserve a loopback port
        without listening on it. Connections fail quickly, but the emitted
        connection objects and captured error, warning, and verbose streams can
        still be inspected for per-record state and accidental secret disclosure.
        #>
        Context PipelineCredentials {

            BeforeEach {
                $reservedPort = New-TestClosedPort
                $unavailablePort = $reservedPort.LocalEndPoint.Port
            }

            AfterEach {
                if ( $reservedPort ) {
                    $reservedPort.Dispose()
                }
            }

            It 'does not reuse username and password from earlier pipeline records' {
                # Arrange
                $password = ConvertTo-SecureString 'test-password' -AsPlainText -Force
                $databases = @(
                    [pscustomobject]@{ DataSource = '127.0.0.1'; Port = $unavailablePort; UserId = 'first-user'; SecurePassword = $password; ConnectTimeout = 1; ConnectRetryCount = 0 }
                    [pscustomobject]@{ DataSource = '127.0.0.1'; Port = $unavailablePort; UserId = 'second-user'; SecurePassword = $password; ConnectTimeout = 1; ConnectRetryCount = 0 }
                    [pscustomobject]@{ DataSource = '127.0.0.1'; Port = $unavailablePort; ConnectTimeout = 1; ConnectRetryCount = 0 }
                )

                # Act
                $output = @( $databases | Connect-TSqlInstance -ErrorAction Continue 2>&1 4>&1 )
                $result = ConvertTo-ConnectInstanceOutput -Records $output
                $connections = $result.Connections
                $errors = $result.Errors
                $messages = $result.Messages

                # Assert
                try {
                    $connections.Count | Should -Be 3
                    $errors.Count | Should -Be 3
                    $connections[0].Credential.UserId | Should -Be 'first-user'
                    $connections[1].Credential.UserId | Should -Be 'second-user'
                    $connections[2].Credential | Should -BeNullOrEmpty
                    @( $messages | Where-Object { $_ -match "^Record 1:.*user ID present: True; password present: True; access token present: False" } ).Count | Should -Be 1
                    @( $messages | Where-Object { $_ -match "^Record 3:.*user ID present: False; password present: False; access token present: False" } ).Count | Should -Be 1
                    @( $messages | Where-Object { $_ -match "^Connection settings: timeout 1s; retry count 0;" } ).Count | Should -Be 3
                    $messages -join "`n" | Should -Not -Match 'first-user|second-user|test-password'
                }
                finally {
                    $connections | ForEach-Object { $_.Dispose() }
                }
            }

            It 'uses each pipeline credential without leaking it to the next record' {
                # Arrange
                $password = ConvertTo-SecureString 'test-password' -AsPlainText -Force
                $databases = @(
                    [pscustomobject]@{ DataSource = '127.0.0.1'; Port = $unavailablePort; InitialCatalog = 'first'; Credential = [pscredential]::new('first-user', $password); ConnectTimeout = 1; ConnectRetryCount = 0 }
                    [pscustomobject]@{ DataSource = '127.0.0.1'; Port = $unavailablePort; InitialCatalog = 'second'; DatabaseCredential = [pscredential]::new('second-user', $password); ConnectTimeout = 1; ConnectRetryCount = 0 }
                    [pscustomobject]@{ DataSource = '127.0.0.1'; Port = $unavailablePort; InitialCatalog = 'third'; ConnectTimeout = 1; ConnectRetryCount = 0 }
                )

                # Act
                $output = @( $databases | Connect-TSqlInstance -ErrorAction Continue 2>&1 )
                $result = ConvertTo-ConnectInstanceOutput -Records $output
                $connections = $result.Connections
                $errors = $result.Errors

                # Assert
                try {
                    $connections.Count | Should -Be 3
                    $errors.Count | Should -Be 3
                    $connections[0].Credential.UserId | Should -Be 'first-user'
                    $connections[1].Credential.UserId | Should -Be 'second-user'
                    $connections[2].Credential | Should -BeNullOrEmpty
                    for ( $index = 0; $index -lt $connections.Count; $index++ ) {
                        $builder = [Microsoft.Data.SqlClient.SqlConnectionStringBuilder]::new($connections[$index].ConnectionString)
                        $builder.InitialCatalog | Should -Be $databases[$index].InitialCatalog
                        $builder.DataSource | Should -Be "127.0.0.1,$unavailablePort"
                    }
                }
                finally {
                    $connections | ForEach-Object { $_.Dispose() }
                }
            }

        }

        Context AccessTokens {

            BeforeEach {
                $reservedPort = New-TestClosedPort
                $unavailablePort = $reservedPort.LocalEndPoint.Port
            }

            AfterEach {
                if ( $reservedPort ) {
                    $reservedPort.Dispose()
                }
            }

            It 'reuses an explicitly supplied token with a fixed server and port' {
                # Arrange
                $databases = @(
                    [pscustomobject]@{ InitialCatalog = 'first' }
                    [pscustomobject]@{ InitialCatalog = 'second' }
                )

                # Act
                $output = @( $databases | Connect-TSqlInstance -DataSource '127.0.0.1' -Port $unavailablePort `
                        -AccessToken 'test-token' -ConnectTimeout 1 -ConnectRetryCount 0 -ErrorAction Continue 2>&1 3>&1 4>&1 )
                $result = ConvertTo-ConnectInstanceOutput -Records $output
                $connections = $result.Connections
                $errors = $result.Errors
                $warnings = $result.Warnings
                $messages = $result.Messages

                # Assert
                try {
                    $connections.Count | Should -Be 2
                    $errors.Count | Should -Be 2
                    $warnings.Count | Should -Be 1
                    $warnings[0].Message | Should -Match '(?i)deprecated.*SecureAccessToken'
                    $warnings[0].Message | Should -Not -Match 'test-token'
                    @( $messages | Where-Object { $_ -eq 'Use the supplied access token for this record.' } ).Count | Should -Be 2
                    $messages -join "`n" | Should -Not -Match 'test-token'
                    for ( $index = 0; $index -lt $connections.Count; $index++ ) {
                        $builder = [Microsoft.Data.SqlClient.SqlConnectionStringBuilder]::new($connections[$index].ConnectionString)
                        $builder.InitialCatalog | Should -Be $databases[$index].InitialCatalog
                        $builder.DataSource | Should -Be "127.0.0.1,$unavailablePort"
                        $connections[$index].AccessToken | Should -Be 'test-token'
                    }
                }
                finally {
                    $connections | ForEach-Object { $_.Dispose() }
                }
            }

            It 'reuses a secure access token for multiple pipeline databases' {
                # Arrange
                $token = ConvertTo-SecureString 'secure-test-token' -AsPlainText -Force
                $databases = @(
                    [pscustomobject]@{ InitialCatalog = 'first' }
                    [pscustomobject]@{ InitialCatalog = 'second' }
                )

                # Act
                $output = @( $databases | Connect-TSqlInstance -DataSource '127.0.0.1' -Port $unavailablePort `
                        -SecureAccessToken $token -ConnectTimeout 1 -ConnectRetryCount 0 -ErrorAction Continue 2>&1 3>&1 4>&1 )
                $result = ConvertTo-ConnectInstanceOutput -Records $output
                $connections = $result.Connections
                $errors = $result.Errors
                $warnings = $result.Warnings
                $messages = $result.Messages

                # Assert
                try {
                    $connections.Count | Should -Be 2
                    $errors.Count | Should -Be 2
                    @( $warnings | Where-Object { $_.Message -match '(?i)deprecated.*SecureAccessToken' } ).Count | Should -Be 0
                    $messages -join "`n" | Should -Not -Match 'secure-test-token'
                    for ( $index = 0; $index -lt $connections.Count; $index++ ) {
                        $connections[$index].Database | Should -Be $databases[$index].InitialCatalog
                        $connections[$index].AccessToken | Should -Be 'secure-test-token'
                    }
                }
                finally {
                    $connections | ForEach-Object { $_.Dispose() }
                }
            }

            It 'accepts a secure access token with a connection string' {
                # Arrange
                $token = ConvertTo-SecureString 'secure-test-token' -AsPlainText -Force
                $database = [pscustomobject]@{ ConnectionString = "Data Source=127.0.0.1,$unavailablePort;Initial Catalog=test;Connect Timeout=1;Connect Retry Count=0" }

                # Act
                $output = @( $database | Connect-TSqlInstance -SecureAccessToken $token -ErrorAction Continue 2>&1 4>&1 )
                $result = ConvertTo-ConnectInstanceOutput -Records $output
                $connections = $result.Connections
                $errors = $result.Errors
                $messages = $result.Messages

                # Assert
                try {
                    $connections.Count | Should -Be 1
                    $errors.Count | Should -Be 1
                    $connections[0].AccessToken | Should -Be 'secure-test-token'
                    $messages -join "`n" | Should -Not -Match 'secure-test-token'
                }
                finally {
                    $connections | ForEach-Object { $_.Dispose() }
                }
            }

            <#
            The local identity endpoint supplies a test token through managed
            identity environment variables. Counting its requests distinguishes
            one acquisition reused across records from an acquisition per record.
            The fixture restores the environment and stops its job during cleanup.
            #>
            It 'reuses one acquired token for multiple pipeline databases' {
                # Arrange
                $identityEndpoint = $null
                $connections = @()

                try {
                    $identityEndpoint = Start-TestIdentityEndpoint
                    $databases = @(
                        [pscustomobject]@{ DataSource = '127.0.0.1'; Port = $unavailablePort; InitialCatalog = 'first'; ConnectTimeout = 1; ConnectRetryCount = 0 }
                        [pscustomobject]@{ DataSource = '127.0.0.1'; Port = $unavailablePort; InitialCatalog = 'second'; ConnectTimeout = 1; ConnectRetryCount = 0 }
                    )

                    # Act
                    $output = @( $databases | Connect-TSqlInstance -AcquireToken -ErrorAction Continue 2>&1 3>&1 4>&1 )
                    $result = ConvertTo-ConnectInstanceOutput -Records $output
                    $connections = $result.Connections
                    $errors = $result.Errors
                    $warnings = $result.Warnings
                    $messages = $result.Messages
                    $requests = @( Receive-Job $identityEndpoint.Job )

                    # Assert
                    $connections.Count | Should -Be 2
                    $errors.Count | Should -Be 2
                    @( $warnings | Where-Object { $_.Message -match '(?i)deprecated.*SecureAccessToken' } ).Count | Should -Be 0
                    @( $requests | Where-Object { $_ -eq 'TokenRequest' } ).Count | Should -Be 1
                    @( $messages | Where-Object { $_ -eq 'Token acquired once; it will be reused for each pipeline record.' } ).Count | Should -Be 1
                    @( $messages | Where-Object { $_ -eq 'Use the acquired token for this record.' } ).Count | Should -Be 2
                    $messages -join "`n" | Should -Not -Match 'test-token'
                    for ( $index = 0; $index -lt $connections.Count; $index++ ) {
                        $builder = [Microsoft.Data.SqlClient.SqlConnectionStringBuilder]::new($connections[$index].ConnectionString)
                        $builder.InitialCatalog | Should -Be $databases[$index].InitialCatalog
                        $builder.DataSource | Should -Be "127.0.0.1,$unavailablePort"
                        $connections[$index].AccessToken | Should -Be 'test-token'
                    }
                }
                finally {
                    try {
                        $connections | ForEach-Object { $_.Dispose() }
                    }
                    finally {
                        if ( $identityEndpoint ) {
                            Stop-TestIdentityEndpoint -Endpoint $identityEndpoint
                        }
                    }
                }
            }

        }
        Context LocalDb -Tag LocalDb {

            BeforeDiscovery {
                $LocalDbIsUnavailable = -Not ( Test-SqlTestLocalDb )

                if ( $LocalDbIsUnavailable ) {
                    Write-Warning "Skip LocalDb-based tests."
                }

            }

            Context LocalTestInstance -Skip:$LocalDbIsUnavailable {

                BeforeAll {
                    $LocalDbInstance = Get-SqlTestLocalInstance
                }

                AfterEach {
                    if ( $Connection ) {
                        $Connection | Disconnect-TSqlInstance
                    }
                }

                It 'connects using pipeline input' {
                    # Act
                    $Connection = $LocalDbInstance | Connect-TSqlInstance

                    # Assert
                    $Connection.State | Should -Be Open
                }

                It 'connects using server properties' {
                    # Act
                    $Connection = Connect-TSqlInstance `
                        -DataSource $LocalDbInstance.DataSource `
                        -ConnectTimeout $LocalDbInstance.ConnectTimeout

                    # Assert
                    $Connection.State | Should -Be Open
                }

                It 'connects using integrated security' {
                    # Act
                    $Connection = Connect-TSqlInstance `
                        -DataSource $LocalDbInstance.DataSource `
                        -IntegratedSecurity `
                        -ConnectTimeout $LocalDbInstance.ConnectTimeout

                    # Assert
                    $Connection.State | Should -Be Open
                }

                It 'connects using a connection string' {
                    # Act
                    $Connection = Connect-TSqlInstance `
                        -ConnectionString $LocalDbInstance.ConnectionString

                    # Assert
                    $Connection.State | Should -Be Open
                }
            }
        }

        Context Docker -Tag Docker {

            BeforeDiscovery {
                $DockerIsUnavailable = -Not ( Test-SqlTestDocker )

                if ( $DockerIsUnavailable ) {
                    Write-Warning "Skip Docker-based tests."
                }
            }

            Context DockerTestDatabase -Skip:$DockerIsUnavailable {

                BeforeAll {
                    $DockerTestInstance = New-SqlTestDockerInstance -AcceptEula -ErrorAction Stop
                }

                AfterEach {
                    if ( $connection ) {
                        $connection | Disconnect-TSqlInstance
                    }
                }

                AfterAll {
                    if ( $DockerTestInstance  ) {
                        $DockerTestInstance  | Remove-SqlTestDockerInstance
                    }
                }

                It 'connects using a pipeline credential object' {
                    # Act
                    $connection = $DockerTestInstance | Select-Object DataSource, Port, DatabaseCredential, TrustServerCertificate | Connect-TSqlInstance

                    # Assert
                    $connection.State | Should -Be Open
                }

                It 'connects using pipeline username and password properties' {
                    # Act
                    $connection = $DockerTestInstance | Select-Object DataSource, Port, UserId, SecurePassword, TrustServerCertificate | Connect-TSqlInstance

                    # Assert
                    $connection.State | Should -Be Open
                }

                It 'connects using a pipeline connection string' {
                    # Act
                    $connection = $DockerTestInstance | Select-Object ConnectionString | Connect-TSqlInstance

                    # Assert
                    $connection.State | Should -Be Open
                }

                <#
                Capture connections as the pipeline emits them so that earlier
                connections can be disconnected even if a later record fails.
                Checking ORIGINAL_LOGIN() also verifies the effective SQL identity.
                #>
                It 'connects to multiple databases using pipeline credential properties' {
                    # Arrange
                    $databases = @(
                        [pscustomobject]@{ DataSource = $DockerTestInstance.DataSource; Port = $DockerTestInstance.Port; InitialCatalog = 'master'; DatabaseCredential = $DockerTestInstance.DatabaseCredential; TrustServerCertificate = $true }
                        [pscustomobject]@{ DataSource = $DockerTestInstance.DataSource; Port = $DockerTestInstance.Port; InitialCatalog = 'tempdb'; DatabaseCredential = $DockerTestInstance.DatabaseCredential; TrustServerCertificate = $true }
                    )
                    $connections = @()
                    try {
                        # Act
                        $databases | Connect-TSqlInstance -ErrorAction Stop |
                            ForEach-Object { $connections += $_ }

                        # Assert
                        $connections.Count | Should -Be 2
                        for ( $index = 0; $index -lt $connections.Count; $index++ ) {
                            $connections[$index].State | Should -Be Open
                            $connections[$index].Database | Should -Be $databases[$index].InitialCatalog
                            $command = $connections[$index].CreateCommand()
                            try {
                                $command.CommandText = 'SELECT ORIGINAL_LOGIN()'
                                $command.ExecuteScalar() | Should -Be $DockerTestInstance.UserId
                            }
                            finally {
                                $command.Dispose()
                            }
                        }
                    }
                    finally {
                        if ( $connections.Count -gt 0 ) {
                            $connections | Disconnect-TSqlInstance
                        }
                    }
                }

                It 'connects to multiple databases using pipeline username and password properties' {
                    # Arrange
                    $databases = @(
                        [pscustomobject]@{ DataSource = $DockerTestInstance.DataSource; Port = $DockerTestInstance.Port; InitialCatalog = 'master'; UserId = $DockerTestInstance.UserId; SecurePassword = $DockerTestInstance.SecurePassword; TrustServerCertificate = $true }
                        [pscustomobject]@{ DataSource = $DockerTestInstance.DataSource; Port = $DockerTestInstance.Port; InitialCatalog = 'tempdb'; UserId = $DockerTestInstance.UserId; SecurePassword = $DockerTestInstance.SecurePassword; TrustServerCertificate = $true }
                    )
                    $connections = @()
                    try {
                        # Act
                        $databases | Connect-TSqlInstance -ConnectTimeout 30 -ErrorAction Stop |
                            ForEach-Object { $connections += $_ }

                        # Assert
                        $connections.Count | Should -Be 2
                        for ( $index = 0; $index -lt $connections.Count; $index++ ) {
                            $connections[$index].State | Should -Be Open
                            $connections[$index].Database | Should -Be $databases[$index].InitialCatalog
                        }
                    }
                    finally {
                        if ( $connections.Count -gt 0 ) {
                            $connections | Disconnect-TSqlInstance
                        }
                    }
                }

                It 'connects to multiple databases using pipeline connection string properties' {
                    # Arrange
                    $databases = @(
                        [pscustomobject]@{ ConnectionString = "$($DockerTestInstance.ConnectionString);Initial Catalog=master" }
                        [pscustomobject]@{ ConnectionString = "$($DockerTestInstance.ConnectionString);Initial Catalog=tempdb" }
                    )
                    $connections = @()
                    try {
                        # Act
                        $databases | Connect-TSqlInstance -ErrorAction Stop |
                            ForEach-Object { $connections += $_ }

                        # Assert
                        $connections.Count | Should -Be 2
                        $connections[0].State | Should -Be Open
                        $connections[0].Database | Should -Be 'master'
                        $connections[1].State | Should -Be Open
                        $connections[1].Database | Should -Be 'tempdb'
                    }
                    finally {
                        if ( $connections.Count -gt 0 ) {
                            $connections | Disconnect-TSqlInstance
                        }
                    }
                }

                <#
                The second connection string deliberately omits credentials.
                Its expected failure proves credentials did not carry over from
                the successful first record; both connection objects need disposal.
                #>
                It 'does not reuse credentials from a previous connection string' {
                    # Arrange
                    $builder = [Microsoft.Data.SqlClient.SqlConnectionStringBuilder]::new($DockerTestInstance.ConnectionString)
                    $builder.Remove('User ID') | Out-Null
                    $builder.Remove('Password') | Out-Null
                    $databases = @(
                        [pscustomobject]@{ ConnectionString = $DockerTestInstance.ConnectionString }
                        [pscustomobject]@{ ConnectionString = $builder.ConnectionString }
                    )
                    $connections = @()
                    try {
                        # Act
                        $output = @()
                        $databases | Connect-TSqlInstance -ErrorAction Continue 2>&1 |
                            ForEach-Object {
                                $output += $_
                                if ( $_ -is [Microsoft.Data.SqlClient.SqlConnection] ) {
                                    $connections += $_
                                }
                            }
                        $errors = @( $output | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] } )

                        # Assert
                        $connections.Count | Should -Be 2
                        $errors.Count | Should -Be 1
                        $connections[0].State | Should -Be Open
                        $connections[1].State | Should -Be Closed
                        $errors[0].Exception | Should -BeOfType ([Microsoft.Data.SqlClient.SqlException])
                    }
                    finally {
                        $connections | ForEach-Object { $_.Dispose() }
                    }
                }

                It 'connects using server properties' {
                    # Act
                    $connection = Connect-TSqlInstance `
                        -DataSource $DockerTestInstance.DataSource `
                        -ConnectTimeout $DockerTestInstance.ConnectTimeout `
                        -UserId $DockerTestInstance.UserId `
                        -Password $DockerTestInstance.SecurePassword `
                        -TrustServerCertificate:$DockerTestInstance.TrustServerCertificate

                    # Assert
                    $connection.State | Should -Be Open
                }

                It 'connects using a connection string' {
                    # Act
                    $connection = Connect-TSqlInstance -ConnectionString $DockerTestInstance.ConnectionString

                    # Assert
                    $connection.State | Should -Be Open
                }
            }
        }

        Context AzureSql -Tag AzureSql {

            <#
            Integrated authentication is attempted only on domain-joined Windows.
            Domain membership is a prerequisite, not proof that the current
            identity is configured and authorized for Azure SQL.
            #>
            BeforeDiscovery {
                $AzureSqlIsUnavailable = -Not ( Test-SqlTestAzure )
                $AzureIntegratedAuthAvailable = $false
                if ( -not $AzureSqlIsUnavailable -and $IsWindows ) {
                    $AzureIntegratedAuthAvailable = (Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop).PartOfDomain
                }

                if ( $AzureSqlIsUnavailable ) {
                    Write-Warning "Skip AzureSql-based tests."
                }

            }

            Context AzureTestDatabase -Skip:$AzureSqlIsUnavailable {

                BeforeAll {
                    $subscription = Get-SqlTestAzureSubscription -ErrorAction Stop
                    $AzureSqlDatabase = New-SqlTestAzureDatabase -Subscription $subscription -ErrorAction Stop
                }

                AfterEach {
                    if ( $connection ) {
                        $connection | Disconnect-TSqlInstance
                    }
                }

                AfterAll {
                    if ( $AzureSqlDatabase ) {
                        $AzureSqlDatabase | Remove-SqlTestAzureDatabase
                    }
                }

                It 'connects using pipeline input' {
                    # Act
                    $connection = $AzureSqlDatabase | Connect-TSqlInstance

                    # Assert
                    $connection.State | Should -Be Open
                }

                It 'connects using properties without an authentication mode' {
                    # Act
                    $connection = Connect-TSqlInstance `
                        -DataSource $AzureSqlDatabase.DataSource `
                        -InitialCatalog $AzureSqlDatabase.InitialCatalog `
                        -ConnectTimeout $AzureSqlDatabase.ConnectTimeout

                    # Assert
                    $connection.State | Should -Be Open
                }

                It 'connects using integrated authentication' -Skip:(-not $AzureIntegratedAuthAvailable) {
                    # Act
                    $connection = Connect-TSqlInstance `
                        -DataSource $AzureSqlDatabase.DataSource `
                        -InitialCatalog $AzureSqlDatabase.InitialCatalog `
                        -Authentication ActiveDirectoryIntegrated `
                        -ConnectTimeout $AzureSqlDatabase.ConnectTimeout

                    # Assert
                    $connection.State | Should -Be Open
                }

                It 'connects using non-interactive default authentication' {
                    # Act
                    $connection = Connect-TSqlInstance `
                        -DataSource $AzureSqlDatabase.DataSource `
                        -InitialCatalog $AzureSqlDatabase.InitialCatalog `
                        -Authentication ActiveDirectoryDefault `
                        -ConnectTimeout $AzureSqlDatabase.ConnectTimeout

                    # Assert
                    $connection.State | Should -Be Open
                }

                It 'connects using interactive authentication' -Tag Interactive -Skip:(-not [Environment]::UserInteractive) {
                    # Act
                    $connection = Connect-TSqlInstance `
                        -DataSource $AzureSqlDatabase.DataSource `
                        -InitialCatalog $AzureSqlDatabase.InitialCatalog `
                        -Authentication ActiveDirectoryInteractive `
                        -ConnectTimeout $AzureSqlDatabase.ConnectTimeout

                    # Assert
                    $connection.State | Should -Be Open
                }

                It 'connects using a connection string' {
                    # Act
                    $connection = Connect-TSqlInstance `
                        -ConnectionString $AzureSqlDatabase.ConnectionString

                    # Assert
                    $connection.State | Should -Be Open
                }

                It 'acquires a token using a connection string' {
                    # Act
                    $connection = Connect-TSqlInstance `
                        -ConnectionString $AzureSqlDatabase.ConnectionString `
                        -AcquireToken

                    # Assert
                    $connection.State | Should -Be Open
                }

                It 'acquires a token using server properties' {
                    # Act
                    $connection = Connect-TSqlInstance `
                        -DataSource $AzureSqlDatabase.DataSource `
                        -InitialCatalog $AzureSqlDatabase.InitialCatalog `
                        -ConnectTimeout $AzureSqlDatabase.ConnectTimeout `
                        -AcquireToken

                    # Assert
                    $connection.State | Should -Be Open
                }

                Context AccessToken {

                    <#
                    Obtain an Azure SQL-scoped token once for the supplied-token
                    variants. The active Azure context must already be authorized
                    to connect to the provisioned test database.
                    #>
                    BeforeAll {
                        $AzureSqlDatabaseWithToken = $AzureSqlDatabase.PsObject.Copy()
                        $AzureSqlDatabaseWithToken | Add-Member SecureAccessToken ( Get-AzAccessToken -ResourceUrl https://database.windows.net ).Token
                    }

                    It 'connects using pipeline input and a secure access token' {
                        # Act
                        $output = @( $AzureSqlDatabaseWithToken | Select-Object DataSource, InitialCatalog, ConnectTimeout |
                            Connect-TSqlInstance -SecureAccessToken $AzureSqlDatabaseWithToken.SecureAccessToken 4>&1 )
                        $connection = $output | Where-Object { $_ -is [Microsoft.Data.SqlClient.SqlConnection] }
                        $messages = @( $output | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] } |
                            ForEach-Object { $_.Message } )

                        # Assert
                        $connection.State | Should -Be Open
                        $messages | Should -Contain 'Use the supplied access token for this record.'
                    }

                    It 'connects using properties and a secure access token' {
                        # Act
                        $connection = Connect-TSqlInstance `
                            -DataSource $AzureSqlDatabaseWithToken.DataSource `
                            -InitialCatalog $AzureSqlDatabaseWithToken.InitialCatalog `
                            -SecureAccessToken $AzureSqlDatabaseWithToken.SecureAccessToken `
                            -ConnectTimeout $AzureSqlDatabaseWithToken.ConnectTimeout

                        # Assert
                        $connection.State | Should -Be Open
                    }

                    It 'connects using a connection string and a secure access token' {
                        # Act
                        $connection = Connect-TSqlInstance `
                            -ConnectionString $AzureSqlDatabaseWithToken.ConnectionString `
                            -SecureAccessToken $AzureSqlDatabaseWithToken.SecureAccessToken

                        # Assert
                        $connection.State | Should -Be Open
                    }
                }
            }
        }
    }
}
