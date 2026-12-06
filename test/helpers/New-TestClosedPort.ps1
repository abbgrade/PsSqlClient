<#
.SYNOPSIS
Reserves a loopback port without listening for connections.

.DESCRIPTION
Returns a bound socket that the caller must dispose after the test.
#>
function New-TestClosedPort {
    $socket = [System.Net.Sockets.Socket]::new(
        [System.Net.Sockets.AddressFamily]::InterNetwork,
        [System.Net.Sockets.SocketType]::Stream,
        [System.Net.Sockets.ProtocolType]::Tcp
    )
    try {
        $socket.ExclusiveAddressUse = $true
        $socket.Bind([System.Net.IPEndPoint]::new([System.Net.IPAddress]::Loopback, 0))
        return $socket
    }
    catch {
        $socket.Dispose()
        throw
    }
}
