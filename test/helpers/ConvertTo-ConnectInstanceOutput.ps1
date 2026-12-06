<#
.SYNOPSIS
Groups captured Connect-TSqlInstance output by record type.

.DESCRIPTION
Returns connections, errors, warnings, and verbose messages from captured command output.
#>
function ConvertTo-ConnectInstanceOutput {
    param(
        # The combined output records from Connect-TSqlInstance.
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]] $Records
    )

    [pscustomobject]@{
        Connections = @($Records | Where-Object { $_ -is [Microsoft.Data.SqlClient.SqlConnection] })
        Errors = @($Records | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] })
        Warnings = @($Records | Where-Object { $_ -is [System.Management.Automation.WarningRecord] })
        Messages = @(
            $Records | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] } |
                ForEach-Object { $_.Message }
        )
    }
}
