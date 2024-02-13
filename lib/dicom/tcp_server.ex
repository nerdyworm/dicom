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

    spawn(fn ->
      # :inet.setopts(client_socket, [{:active, true}])
      state = %State{socket: client_socket}
      handle_client(state)
    end)

    loop(listen_socket)
  end

  defp handle_client(%State{socket: socket} = state) do
    socket
    |> :gen_tcp.recv(0)
    |> handle_message(state)
  end

  defp handle_message({:ok, message}, state) do
    message = <<state.buffer::binary, message::binary>>

    case decode_pdu(message) do
      {:ok, type, pdu, rest} ->
        handle_pdu({:ok, type, pdu}, %State{state | buffer: rest})

      {:error, _} ->
        IO.puts(".")
        handle_client(%State{state | buffer: message})
    end
  end

  defp handle_message({:error, error}, state) do
    IO.puts("ERROR: #{inspect(error)}")
    :gen_tcp.close(state.socket)
  end

  def handle_pdu({:ok, 1, pdu}, state) do
    {:ok, called_ae, calling_at, r, _supported_context, _rest} = decode(nil, pdu)

    supported_contexts = [{1, "1.2.840.10008.1.2.1"}]

    response =
      Dicom.AssociateAc.encode(
        called_ae,
        calling_at,
        r,
        supported_contexts,
        16384,
        "1.2.276.0.7230010.3.0.3.6.4",
        "dicom-ex"
      )

    :gen_tcp.send(state.socket, response)
    # IO.puts("sent reponse")
    # dbg(rest, limit: :infinity)
    handle_client(state)
  end

  def handle_pdu({:ok, 4, pdu}, state) do
    case Dicom.PDataTf.decode(pdu) do
      {:ok, [{_pr_cid, true, true, raw}]} ->
        data = Dicom.DataElements.decode(raw)
        dbg(data)

        handle_client(%State{state | blob: <<>>})

      {:ok, [{_, false, false, raw}]} ->
        # IO.puts("false false acc blob_size=#{byte_size(state.blob)}")
        handle_client(%State{state | blob: <<state.blob::binary, raw::binary>>})

      {:ok, [{pr_cid, true, false, raw}]} ->
        File.write!("/tmp/out", <<state.blob::binary, raw::binary>>)

        response =
          encode_c_store_scp(
            "encoding /explicity/little/big/etc",
            "1.2.840.10008.5.1.4.1.1.7",
            0,
            "1.2.826.0.1.3680043.8.1055.1.20111103112244831.30826609.78057758"
          )

        item = %{
          pr_cid: pr_cid,
          is_last: true,
          is_command: true,
          pdv_data: response
        }

        response = Dicom.PDataTf.encode(item)
        dbg(response, limit: :infinity)

        :gen_tcp.send(state.socket, response)
        handle_client(%State{state | blob: <<>>})

      {:ok, [{pr_cid, last?, command?, raw}]} ->
        dbg({:unhandled, pr_cid, last?, command?, byte_size(raw)})
        handle_client(state)
    end
  end

  def handle_pdu({:ok, 5, pdu}, state) do
    {:ok, r, _rest} = Dicom.ReleaseRequest.decode(pdu)

    response = Dicom.ReleaseResponse.encode(r)
    :gen_tcp.send(state.socket, response)
    handle_client(state)
  end

  def decode_pdu(<<pdu_type, _, pdu_size::32, _::binary>> = message) do
    case Dicom.Utils.split(message, pdu_size + 6) do
      {:ok, pdu, rest} ->
        {:ok, pdu_type, pdu, rest}

      :error ->
        {:error, message}
    end
  end

  def decode(flow, <<0x01, _::size(8), _length::size(32), data::binary>>) do
    decode_called_and_calling(flow, data)
  end

  def decode_called_and_calling(
        _flow,
        <<_::16, _::16, called_ae::128-bitstring, calling_ae::128-bitstring, r::256-bitstring,
          data::binary>>
      ) do
    {:ok, contexts, rest} = Dicom.VariableItemsRequest.decode(data)
    {:ok, called_ae, calling_ae, r, contexts, rest}
  end

  def encode_c_store_scp(strategry, uid, rqid, stored_uid) do
    info = %{
      {0x0000, 0x0002, "UI"} => uid,
      {0x0000, 0x0100, "US"} => 0x8001,
      {0x0000, 0x0120, "US"} => rqid,
      {0x0000, 0x0800, "US"} => 0x0101,
      {0x0000, 0x0900, "US"} => 0x0000,
      {0x0000, 0x1000, "UI"} => stored_uid
    }

    data = Dicom.DataElements.encode(info)
    header = Dicom.DataElements.encode(0, 0, "UL", byte_size(data))
    <<header::binary, data::binary>>
  end
end
