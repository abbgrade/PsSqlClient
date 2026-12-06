---
external help file: PsSqlClient.dll-Help.xml
Module Name: PsSqlClient
online version: https://abbgrade.github.io/PsSqlClient/docs/Disconnect-TSqlInstance.html
schema: 2.0.0
title: Disconnect-TSqlInstance
---

# Disconnect-TSqlInstance

## SYNOPSIS
Closes a SQL Server connection.

## SYNTAX

```
Disconnect-TSqlInstance [[-Connection] <SqlConnection>] [-ProgressAction <ActionPreference>]
 [<CommonParameters>]
```

## DESCRIPTION
Closes the specified connection. If `-Connection` is omitted, the module's current connection is used. When that is the current module connection, it is cleared after closing.

## EXAMPLES

### Example 1
```powershell
$connection = Connect-TSqlInstance -DataSource 'localhost' -InitialCatalog 'MyDatabase' -IntegratedSecurity
$connection | Disconnect-TSqlInstance
```

Replace the server and database names with values available in your environment. The command closes the connection and produces no success output.

## PARAMETERS

### -Connection
The connection to close. If omitted, uses the current module connection. Accepts a `Microsoft.Data.SqlClient.SqlConnection` from the pipeline.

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

### None
## NOTES

## RELATED LINKS
