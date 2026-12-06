---
external help file: PsSqlClient.dll-Help.xml
Module Name: PsSqlClient
online version: https://abbgrade.github.io/PsSqlClient/docs/Test-TSqlConnection.html
schema: 2.0.0
title: Test-TSqlConnection
---

# Test-TSqlConnection

## SYNOPSIS
Tests whether a SQL Server connection is open and its current database is online.

## SYNTAX

```
Test-TSqlConnection [[-Connection] <SqlConnection>] [-Reconnect] [-ProgressAction <ActionPreference>]
 [<CommonParameters>]
```

## DESCRIPTION
Returns `$true` when the connection is open and a query confirms that its current database is online; otherwise, returns `$false`. The command does not create or close a connection. With `-Reconnect`, it attempts to reopen the connection if the database-status query raises a SQL error, then tests the database again.

## EXAMPLES

### Example 1
```powershell
$connection = Connect-TSqlInstance -DataSource 'localhost' -InitialCatalog 'MyDatabase' -IntegratedSecurity
Test-TSqlConnection -Connection $connection
$connection | Disconnect-TSqlInstance
```

Replace the server and database names with values available in your environment. The test returns `$true` when the connection and database are ready, and `$false` when they are not.

## PARAMETERS

### -Connection
The SQL Server connection to test. If omitted, uses the current module connection. Accepts a `Microsoft.Data.SqlClient.SqlConnection` from the pipeline.

```yaml
Type: SqlConnection
Parameter Sets: (All)
Aliases:

Required: False
Position: 0
Default value: None
Accept pipeline input: True (ByValue)
Accept wildcard characters: False
```

### -Reconnect
If the database-status query raises a SQL error, attempts to reopen the connection and rerun the database check. It does not retry when the connection is already closed before the check.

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

### Microsoft.Data.SqlClient.SqlConnection

## OUTPUTS

### System.Boolean

## NOTES

## RELATED LINKS
