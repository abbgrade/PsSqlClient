---
external help file: PsSqlClient.dll-Help.xml
Module Name: PsSqlClient
online version: https://abbgrade.github.io/PsSqlClient/docs/Export-TSqlTable.html
schema: 2.0.0
title: Export-TSqlTable
---

# Export-TSqlTable

## SYNOPSIS
Bulk-copies PowerShell objects into a SQL Server table.

## SYNTAX

```
Export-TSqlTable [-InputObject] <PSObject> [-Table] <String> [-BatchSize <Int32>] [-Timeout <Int32>]
 [-CheckConstraints] [-FireTriggers] [-KeepIdentity] [-KeepNulls] [-TableLock] [-UseInternalTransaction]
 [-ColumnMapping <Hashtable>] [-Connection <SqlConnection>] [-ProgressAction <ActionPreference>]
 [<CommonParameters>]
```

## DESCRIPTION
Accepts objects from the pipeline, creates a tabular data set from their properties, and bulk-copies the rows to the destination table. The input objects should expose compatible properties and value types. Use `-ColumnMapping` when source property names differ from destination column names. If `-Connection` is omitted, the current module connection is used. The command writes no success output.

## EXAMPLES

### Example 1
```powershell
$connection = Connect-TSqlInstance -DataSource 'localhost' -InitialCatalog 'MyDatabase' -IntegratedSecurity
Invoke-TSqlCommand -Text 'CREATE TABLE #Import (Id int, Name nvarchar(100))'
@(
    [pscustomobject]@{ Id = 1; Name = 'Ada' }
    [pscustomobject]@{ Id = 2; Name = 'Grace' }
) | Export-TSqlTable -Table '#Import'
Get-TSqlValue -Text 'SELECT COUNT(*) FROM #Import'
Invoke-TSqlCommand -Text 'DROP TABLE #Import'
$connection | Disconnect-TSqlInstance
```

Replace the server and database names with values available in your environment. The scalar query returns `2`; bulk-copy itself does not emit rows.

## PARAMETERS

### -BatchSize
The number of rows in each batch sent to the server. If omitted, the SqlClient default is used.

```yaml
Type: Int32
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -CheckConstraints
Checks table constraints while copying rows.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: False
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -ColumnMapping
A hashtable mapping source object property names to destination table column names.

```yaml
Type: Hashtable
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Connection
The SQL Server connection to use. If omitted, uses the current module connection.

```yaml
Type: SqlConnection
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -FireTriggers
Fires insert triggers on the destination table during the bulk copy.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: False
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -InputObject
The object whose properties supply a row. Accepts objects from the pipeline.

```yaml
Type: PSObject
Parameter Sets: (All)
Aliases:

Required: True
Position: 0
Default value: None
Accept pipeline input: True (ByValue)
Accept wildcard characters: False
```

### -KeepIdentity
Preserves identity values from the input instead of letting SQL Server generate them.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: False
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -KeepNulls
Preserves null input values in destination columns instead of applying column defaults.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: False
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -Table
The destination table name, optionally schema-qualified (for example, `dbo.Import`).

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: True
Position: 1
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -TableLock
Requests a bulk-update table lock while copying rows.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: False
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -Timeout
The bulk-copy timeout in seconds. If omitted, the SqlClient default is used.

```yaml
Type: Int32
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -UseInternalTransaction
Uses an internal transaction for the bulk-copy operation.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: False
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

### System.Management.Automation.PSObject
### System.Nullable`1[[System.Int32, System.Private.CoreLib, Version=5.0.0.0, Culture=neutral, PublicKeyToken=7cec85d7bea7798e]]
### System.Management.Automation.SwitchParameter
## OUTPUTS

### None
## NOTES

## RELATED LINKS
