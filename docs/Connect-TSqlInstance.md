---
external help file: PsSqlClient.dll-Help.xml
Module Name: PsSqlClient
online version: https://abbgrade.github.io/PsSqlClient/docs/Connect-TSqlInstance.html
schema: 2.0.0
title: Connect-TSqlInstance
---

# Connect-TSqlInstance

## SYNOPSIS
Opens a SQL Server or Azure SQL connection.

## SYNTAX

### Properties_Basic (Default)
```
Connect-TSqlInstance [-DataSource] <String> [-Port <Int32>] [[-InitialCatalog] <String>]
 [-TrustServerCertificate] [-ConnectTimeout <Int32>] [-ConnectRetryCount <Int32>]
 [-ConnectRetryInterval <Int32>] [-Authentication <SqlAuthenticationMethod>] [-IntegratedSecurity]
 [-Credential <PSCredential>] [-UserId <String>] [-Password <SecureString>]
 [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

### ConnectionString
```
Connect-TSqlInstance [-ConnectionString] <String> [-Authentication <SqlAuthenticationMethod>]
 [-IntegratedSecurity] [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

### ConnectionString_withToken
```
Connect-TSqlInstance [-ConnectionString] <String> [-Authentication <SqlAuthenticationMethod>]
 [-IntegratedSecurity] -AccessToken <String> [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

### ConnectionString_acquireToken
```
Connect-TSqlInstance [-ConnectionString] <String> [-Authentication <SqlAuthenticationMethod>]
 [-IntegratedSecurity] [-AcquireToken] [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

### ConnectionString_withSecureToken
```
Connect-TSqlInstance [-ConnectionString] <String> [-Authentication <SqlAuthenticationMethod>]
 [-IntegratedSecurity] -SecureAccessToken <SecureString> [-ProgressAction <ActionPreference>]
 [<CommonParameters>]
```

### Properties_Basic_withToken
```
Connect-TSqlInstance [-DataSource] <String> [-Port <Int32>] [-InitialCatalog] <String>
 [-TrustServerCertificate] [-ConnectTimeout <Int32>] [-ConnectRetryCount <Int32>]
 [-ConnectRetryInterval <Int32>] [-Authentication <SqlAuthenticationMethod>] [-IntegratedSecurity]
 -AccessToken <String> [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

### Properties_Basic_withSecureToken
```
Connect-TSqlInstance [-DataSource] <String> [-Port <Int32>] [-InitialCatalog] <String>
 [-TrustServerCertificate] [-ConnectTimeout <Int32>] [-ConnectRetryCount <Int32>]
 [-ConnectRetryInterval <Int32>] [-Authentication <SqlAuthenticationMethod>] [-IntegratedSecurity]
 -SecureAccessToken <SecureString> [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

### Properties_Basic_acquireToken
```
Connect-TSqlInstance [-DataSource] <String> [-Port <Int32>] [-InitialCatalog] <String>
 [-ConnectTimeout <Int32>] [-ConnectRetryCount <Int32>] [-ConnectRetryInterval <Int32>]
 [-Authentication <SqlAuthenticationMethod>] [-IntegratedSecurity] [-AcquireToken] [-Resource <String>]
 [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

### Properties_Credential
```
Connect-TSqlInstance [-DataSource] <String> [-Port <Int32>] [[-InitialCatalog] <String>]
 [-TrustServerCertificate] [-ConnectTimeout <Int32>] [-ConnectRetryCount <Int32>]
 [-ConnectRetryInterval <Int32>] [-Authentication <SqlAuthenticationMethod>] [-IntegratedSecurity]
 -UserId <String> -Password <SecureString> [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

### Properties_CredentialObject
```
Connect-TSqlInstance [-DataSource] <String> [-Port <Int32>] [[-InitialCatalog] <String>]
 [-TrustServerCertificate] [-ConnectTimeout <Int32>] [-ConnectRetryCount <Int32>]
 [-ConnectRetryInterval <Int32>] [-Authentication <SqlAuthenticationMethod>] [-IntegratedSecurity]
 [-Credential <PSCredential>] [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

## DESCRIPTION
Opens a `Microsoft.Data.SqlClient.SqlConnection` and sets it as the module's current connection. You can provide a connection string or connection properties. Authentication options include integrated security, SQL credentials, an access token, or a token acquired with Azure Identity's `DefaultAzureCredential`. Commands that accept `-Connection` use this current connection when that parameter is omitted.

If you use Az.Accounts in the same PowerShell session, import it before PsSqlClient. Loading PsSqlClient first can cause Azure assembly conflicts and token acquisition errors. If this happens, start a new session and import Az.Accounts first. Az.Accounts is not required for all Azure authentication methods.

For pipeline input, authentication is determined for each record after its properties are bound. Supply a `PSCredential` in a `Credential` or `DatabaseCredential` property, or supply both `UserId` and `Password` (or `SecurePassword`) properties. A connection-string property can also contain credentials. `UserId` and `Password` must be supplied together.

When using per-record `Credential` or `DatabaseCredential` properties, provide connection options such as `ConnectTimeout` on the pipeline objects too: passing those options as named arguments can cause PowerShell to select a different parameter set before binding the credential. For a credential shared by all records, pass `-Credential` explicitly instead.

When `-AcquireToken` is specified, the token is acquired once per command invocation and reused for all pipeline records. An explicitly supplied `-AccessToken` or `-SecureAccessToken` is likewise reused. The token must be valid for every target and remain valid for the duration of the operation; it is not refreshed between records. SqlClient requires the secure token to be converted to a string in memory.

When piping objects that contain both `ConnectionString` and `DataSource` properties with a named token, select either the connection-string property or the server and database properties to avoid ambiguous parameter-set binding.

## EXAMPLES

### Example 1
```powershell
$connection = Connect-TSqlInstance -DataSource 'localhost' -InitialCatalog 'MyDatabase' -IntegratedSecurity
$connection.State
$connection | Disconnect-TSqlInstance
```

Replace the server and database names with values available in your environment. The connection state is `Open`.

### Example 2
```powershell
$connection = Connect-TSqlInstance `
    -DataSource 'myserver.database.windows.net' `
    -InitialCatalog 'MyDatabase' `
    -AcquireToken
$connection | Disconnect-TSqlInstance
```

Use this form for Azure SQL when a `DefaultAzureCredential` identity is configured and authorized to access the database. The command returns an open SQL connection.

### Example 3
```powershell
$databases = @(
    [pscustomobject]@{ DataSource = 'myserver.database.windows.net'; InitialCatalog = 'Database1' }
    [pscustomobject]@{ DataSource = 'myserver.database.windows.net'; InitialCatalog = 'Database2' }
)
$connections = @( $databases | Connect-TSqlInstance -AcquireToken )
$connections | Disconnect-TSqlInstance
```

With an authorized `DefaultAzureCredential` identity and access to both Azure SQL databases, this acquires one token and uses it for both connections. Replace the server and database names with values available in your environment.

### Example 4
```powershell
Import-Module Az.Accounts
Import-Module PsSqlClient
Connect-AzAccount
$token = (Get-AzAccessToken -ResourceUrl 'https://database.windows.net').Token
$connection = Connect-TSqlInstance -DataSource 'myserver.database.windows.net' -InitialCatalog 'MyDatabase' -SecureAccessToken $token
$connection | Disconnect-TSqlInstance
```

With an Azure account authorized for the target database, this uses the secure token returned by Az.Accounts. Replace the server and database names with values available in your environment. The command returns an open SQL connection.

## PARAMETERS

### -AccessToken
Deprecated. Use `-SecureAccessToken` instead. An access token to use for token-based authentication; the token must be valid for the target SQL service. Using this parameter emits a warning.

```yaml
Type: String
Parameter Sets: ConnectionString_withToken, Properties_Basic_withToken
Aliases:

Required: True
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -AcquireToken
Acquires one token per invocation using Azure Identity's `DefaultAzureCredential` and reuses it for each pipeline record. Use a configured identity with permission to access every target database.

```yaml
Type: SwitchParameter
Parameter Sets: ConnectionString_acquireToken, Properties_Basic_acquireToken
Aliases:

Required: True
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Authentication
The SqlClient authentication method. If omitted, the module selects a default based on the connection and authentication inputs; Azure SQL without explicit credentials uses Active Directory default authentication.

```yaml
Type: SqlAuthenticationMethod
Parameter Sets: (All)
Aliases:
Accepted values: NotSpecified, SqlPassword, ActiveDirectoryPassword, ActiveDirectoryIntegrated, ActiveDirectoryInteractive, ActiveDirectoryServicePrincipal, ActiveDirectoryDeviceCodeFlow, ActiveDirectoryManagedIdentity, ActiveDirectoryMSI, ActiveDirectoryDefault, ActiveDirectoryWorkloadIdentity

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -ConnectRetryCount
The number of connection retry attempts. `-RetryCount` is an alias.

```yaml
Type: Int32
Parameter Sets: Properties_Basic, Properties_Basic_withToken, Properties_Basic_withSecureToken, Properties_Basic_acquireToken, Properties_Credential, Properties_CredentialObject
Aliases: RetryCount

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -ConnectRetryInterval
The delay in seconds between connection retry attempts. `-RetryInterval` is an alias.

```yaml
Type: Int32
Parameter Sets: Properties_Basic, Properties_Basic_withToken, Properties_Basic_withSecureToken, Properties_Basic_acquireToken, Properties_Credential, Properties_CredentialObject
Aliases: RetryInterval

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -ConnectTimeout
The connection timeout in seconds. If omitted, the SqlClient default is used. The module raises the timeout if needed to cover the configured retry count and interval.

```yaml
Type: Int32
Parameter Sets: Properties_Basic, Properties_Basic_withToken, Properties_Basic_withSecureToken, Properties_Basic_acquireToken, Properties_Credential, Properties_CredentialObject
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -ConnectionString
The complete connection string. For token-based authentication, use this parameter set together with `-AccessToken`, `-SecureAccessToken`, or `-AcquireToken`.

```yaml
Type: String
Parameter Sets: ConnectionString
Aliases:

Required: True
Position: 0
Default value: None
Accept pipeline input: True (ByPropertyName, ByValue)
Accept wildcard characters: False
```

```yaml
Type: String
Parameter Sets: ConnectionString_withToken, ConnectionString_acquireToken, ConnectionString_withSecureToken
Aliases:

Required: True
Position: 0
Default value: None
Accept pipeline input: True (ByPropertyName, ByValue)
Accept wildcard characters: False
```

### -Credential
A `PSCredential` containing the user name and password for credential-based authentication. Pipeline objects can supply this as `Credential` or `DatabaseCredential`.

```yaml
Type: PSCredential
Parameter Sets: Properties_Basic, Properties_CredentialObject
Aliases: DatabaseCredential

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -DataSource
The SQL Server or Azure SQL server name. `-Server`, `-ServerName`, and `-ServerInstance` are aliases.

```yaml
Type: String
Parameter Sets: Properties_Basic, Properties_Basic_withToken, Properties_Basic_withSecureToken, Properties_Basic_acquireToken, Properties_Credential, Properties_CredentialObject
Aliases: Server, ServerName, ServerInstance

Required: True
Position: 0
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -InitialCatalog
The database to connect to. It is optional for basic and credential parameter sets and required when using an access token or acquiring a token with the properties parameter sets. `-Database` and `-DatabaseName` are aliases.

```yaml
Type: String
Parameter Sets: Properties_Basic, Properties_Credential, Properties_CredentialObject
Aliases: Database, DatabaseName

Required: False
Position: 1
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

```yaml
Type: String
Parameter Sets: Properties_Basic_withToken, Properties_Basic_withSecureToken, Properties_Basic_acquireToken
Aliases: Database, DatabaseName

Required: True
Position: 1
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -IntegratedSecurity
Enables integrated authentication using the connection's integrated-security setting.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Password
The password for `-UserId`, supplied as a `SecureString`. `-SecurePassword` is an alias.

```yaml
Type: SecureString
Parameter Sets: Properties_Basic
Aliases: SecurePassword

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

```yaml
Type: SecureString
Parameter Sets: Properties_Credential
Aliases: SecurePassword

Required: True
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -Port
The SQL Server port. When supplied, it is appended to the data source.

```yaml
Type: Int32
Parameter Sets: Properties_Basic, Properties_Basic_withToken, Properties_Basic_withSecureToken, Properties_Basic_acquireToken, Properties_Credential, Properties_CredentialObject
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -Resource
The Azure resource for token acquisition. Defaults to `https://database.windows.net`; the module requests the `/.default` scope for this resource.

```yaml
Type: String
Parameter Sets: Properties_Basic_acquireToken
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -SecureAccessToken
An access token supplied as a `SecureString`, such as the token returned by `Get-AzAccessToken`. It cannot be combined with `-AccessToken` or `-AcquireToken`.

```yaml
Type: SecureString
Parameter Sets: ConnectionString_withSecureToken, Properties_Basic_withSecureToken
Aliases:

Required: True
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -TrustServerCertificate
Trusts the server certificate without validating it. Use only when appropriate for your environment because this bypasses certificate validation.

```yaml
Type: SwitchParameter
Parameter Sets: Properties_Basic, Properties_Basic_withToken, Properties_Basic_withSecureToken, Properties_Credential, Properties_CredentialObject
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -UserId
The user name for credential-based authentication. Supply it with `-Password`.

```yaml
Type: String
Parameter Sets: Properties_Basic
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

```yaml
Type: String
Parameter Sets: Properties_Credential
Aliases:

Required: True
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -ProgressAction
Controls how PowerShell responds to progress updates.

```yaml
Type: ActionPreference
Parameter Sets: (All)
Aliases: proga

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### CommonParameters
This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutVariable, -OutBuffer, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](http://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### System.String
### System.Nullable`1[[System.Int32, System.Private.CoreLib, Version=5.0.0.0, Culture=neutral, PublicKeyToken=7cec85d7bea7798e]]
### System.Security.SecureString
### System.Int32
## OUTPUTS

### Microsoft.Data.SqlClient.SqlConnection
## NOTES

## RELATED LINKS
