---
external help file: PsSqlClient.dll-Help.xml
Module Name: PsSqlClient
online version: https://abbgrade.github.io/PsSqlClient/docs/Invoke-TSqlCommand.html
schema: 2.0.0
title: Invoke-TSqlCommand
---

# Invoke-TSqlCommand

## SYNOPSIS
Runs SQL text, a SQL file, or a stored procedure and writes returned rows to the pipeline.

## SYNTAX

### Text (Default)
```
Invoke-TSqlCommand [-Text] <String> [[-Parameter] <Hashtable>] [-Timeout <Int32>] [-Connection <SqlConnection>]
 [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

### TextFile
```
Invoke-TSqlCommand [-InputFile] <FileInfo> [[-Parameter] <Hashtable>] [-Timeout <Int32>]
 [-Connection <SqlConnection>] [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

### StoredProcedure
```
Invoke-TSqlCommand [-Procedure] <String> [-Schema <String>] [-Database <String>] [[-Parameter] <Hashtable>]
 [-Timeout <Int32>] [-Connection <SqlConnection>] [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

## DESCRIPTION
Executes a SQL text command by default. Use `-InputFile` to read SQL text from a file, or `-Procedure` to execute a stored procedure. Hashtable entries supplied through `-Parameter` are sent as SQL parameters. Each row from each result set is returned as a PowerShell object. If `-Connection` is omitted, the current module connection is used.

## EXAMPLES

### Example 1
```powershell
$connection = Connect-TSqlInstance -DataSource 'localhost' -InitialCatalog 'MyDatabase' -IntegratedSecurity
$rows = Invoke-TSqlCommand -Text 'SELECT @Id AS Id' -Parameter @{ Id = 42 }
$rows
$connection | Disconnect-TSqlInstance
```

Replace the server and database names with values available in your environment. The example returns a row whose `Id` property is `42`.

## PARAMETERS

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

### -Database
The database qualifier for the stored procedure. Applies only with `-Procedure`.

```yaml
Type: String
Parameter Sets: StoredProcedure
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -InputFile
The path to a file containing SQL text to execute.

```yaml
Type: FileInfo
Parameter Sets: TextFile
Aliases:

Required: True
Position: 0
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -Parameter
A hashtable of SQL parameter names and values. Use this instead of interpolating values into SQL text.

```yaml
Type: Hashtable
Parameter Sets: (All)
Aliases:

Required: False
Position: 1
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -Procedure
The stored procedure name to execute.

```yaml
Type: String
Parameter Sets: StoredProcedure
Aliases:

Required: True
Position: 0
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -Schema
The schema qualifier for the stored procedure. Applies only with `-Procedure`.

```yaml
Type: String
Parameter Sets: StoredProcedure
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -Text
The SQL text to execute. This is the default parameter set; `-Command` and `-Query` are aliases.

```yaml
Type: String
Parameter Sets: Text
Aliases: Command, Query

Required: True
Position: 0
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -Timeout
The command timeout in seconds. If omitted, the SqlClient default is used.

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
### System.IO.FileInfo
### System.Collections.Hashtable
### System.Nullable`1[[System.Int32, System.Private.CoreLib, Version=5.0.0.0, Culture=neutral, PublicKeyToken=7cec85d7bea7798e]]
## OUTPUTS

### System.Management.Automation.PSObject
## NOTES

## RELATED LINKS
