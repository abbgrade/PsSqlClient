<#
.SYNOPSIS
Finds an available loopback TCP port for a test.

.DESCRIPTION
Binds a listener to port zero, reads the assigned port, and then releases it.
#>
function Get-FreeTcpPort {
    $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
    try {
        $listener.Start()
        return $listener.LocalEndpoint.Port
    }
    finally {
        $listener.Stop()
    }
}
