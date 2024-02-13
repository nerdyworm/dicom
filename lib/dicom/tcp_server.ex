defmodule TcpServer do
  defmodule State do
    defstruct socket: nil, buffer: <<>>, blob: <<>>
  end

  def start(port_no) do
    {:ok, listen_socket} =
      :gen_tcp.listen(port_no, [:binary, packet: 0, active: false, reuseaddr: true])

    IO.puts("Listening on port #{port_no}")
    loop(listen_socket)
  end

  defp loop(listen_socket) do
    {:ok, client_socket} = :gen_tcp.accept(listen_socket)

    {:ok, pid} = Dicom.SocketServer.start_link(client_socket)
    :inet.setopts(client_socket, [{:active, true}])
    :ok = :gen_tcp.controlling_process(client_socket, pid)

    loop(listen_socket)
  end
end
