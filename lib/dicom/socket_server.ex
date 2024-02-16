defmodule Dicom.SocketServer do
  use GenServer

  defmodule State do
    defstruct socket: nil, buffer: <<>>, blob: <<>>, request_uid: nil, request_id: nil, affected_uid: nil, verify: false, context_map: %{}, calling_ae: nil, called_ae: nil
  end

  def start_link(socket) do
    GenServer.start_link(__MODULE__, socket)
  end

  def init(socket) do
    {:ok, %State{socket: socket}}
  end

  def handle_info({:tcp_closed, _}, state) do
    {:stop, :normal, state}
  end

  def handle_info({:tcp, _, data}, state) do
    state = handle_message({:ok, data}, state)
    {:noreply, state}
  end

  defp handle_message({:ok, message}, %{buffer: buffer} = state) do
    message = <<buffer::binary, message::binary>>

    case decode_pdu(message) do
      {:ok, type, pdu, rest} ->
        state = handle_pdu({:ok, type, pdu}, state)
        handle_message({:ok, rest}, %State{state | buffer: <<>>})

      :error ->
        %State{state | buffer: message}
    end
  end

  defp handle_message({:error, error}, state) do
    IO.puts("ERROR: #{inspect(error)}")
    :gen_tcp.close(state.socket)
  end

  def handle_pdu({:ok, 1, pdu}, state) do
    max_length = 65536

    {:ok, called_ae, calling_ae, r, contexts, _max_length, class, version_name} =
      decode_associate_request(nil, pdu)

    {:ok, supported_contexts, context_map} = Dicom.Conformance.supported(contexts)

    response =
      Dicom.AssociateAc.encode(
        called_ae,
        calling_ae,
        r,
        supported_contexts,
        max_length,
        class,
        version_name
      )

    :gen_tcp.send(state.socket, response)
    %State{state | called_ae: called_ae, calling_ae: calling_ae, context_map: context_map}
  end

  def handle_pdu({:ok, 4, pdu}, %{context_map: context_map} = state) do
    {:ok, [{pr_cid, last?, command?, raw}], _} = Dicom.PDataTf.decode(pdu)

    tag =
      case context_map do
        %{^pr_cid => value} ->
          value

        _ ->
          :missing
      end

    handle_pdv_item(tag, pr_cid, last?, command?, raw, state)
  end

  def handle_pdu({:ok, 5, pdu}, state) do
    {:ok, r, _rest} = Dicom.ReleaseRequest.decode(pdu)

    response = Dicom.ReleaseResponse.encode(r)
    :gen_tcp.send(state.socket, response)
    state
  end

  def handle_pdv_item({:verification, ts}, pr_cid, true, true, raw, state) do
    new_blob = <<state.blob::binary, raw::binary>>
    data = Dicom.DataElements.decode({:implicit, :little}, new_blob)

    %{
      {0x0, 0x0002} => request_uid,
      {0x0, 0x0110} => request_id
    } = Dicom.DataElements.elements_to_map(data)

    data = Dicom.DataElements.elements_to_map(data)

    {:ok, _} = GenServer.call(Dicom.SocketClient, {:cecho, data}, 5000)

    # how to handle fail here, lol
    response = Dicom.CEchoScp.encode(ts, request_uid, request_id)

    item = %{
      pr_cid: pr_cid,
      is_last: true,
      is_command: true,
      pdv_data: response
    }

    response = Dicom.PDataTf.encode(item)

    :gen_tcp.send(state.socket, response)
    %State{state | blob: <<>>}
  end

  def handle_pdv_item({a, b}, pr_cid, true, true, raw, state) do
    new_blob = <<state.blob::binary, raw::binary>>
    data = Dicom.DataElements.decode({:implicit, :little}, new_blob)

    %{
      {0x0, 0x02} => request_uid,
      {0x0, 0x0110} => request_id,
      {0x0, 0x1000} => affected_uid
    } = Dicom.DataElements.elements_to_map(data)

    %State{state | blob: <<>>, request_uid: request_uid, request_id: request_id, affected_uid: affected_uid}
  end

  def handle_pdv_item(_, _, false, false, raw, state) do
    %State{state | blob: <<state.blob::binary, raw::binary>>}
  end

  def handle_pdv_item(_, pr_cid, true, false, raw, state) do
    entire_dicom_file_in_memory = <<state.blob::binary, raw::binary>>
    File.write!("/tmp/#{state.affected_uid}", entire_dicom_file_in_memory)

    # dbg(state)
    # :timer.sleep(5000)

    # lua callbacks
    # all on instance hooks

    # run(metadata, path, association request)
    # - update metadata (need dicom writing, ohh thats hard)
    # - move files to local directories
    # - storescp to other servers

    response =
      encode_c_store_scp(
        {:implicit, :little},
        state.request_uid,
        state.request_id,
        state.affected_uid
      )

    item = %{
      pr_cid: pr_cid,
      is_last: true,
      is_command: true,
      pdv_data: response
    }

    response = Dicom.PDataTf.encode(item)
    IO.puts("recv file")
    :gen_tcp.send(state.socket, response)
    %State{state | blob: <<>>}
  end

  def decode_pdu(<<pdu_type, _, pdu_size::32, _::binary>> = message) do
    case Dicom.Utils.split(message, pdu_size + 6) do
      {:ok, pdu, rest} ->
        {:ok, pdu_type, pdu, rest}

      :error ->
        :error
    end
  end

  def decode_pdu(_) do
    :error
  end

  def decode_associate_request(flow, <<0x01, _::size(8), _length::size(32), data::binary>>) do
    decode_called_and_calling(flow, data)
  end

  def decode_called_and_calling(
        _flow,
        <<_::16, _::16, called_ae::128-bitstring, calling_ae::128-bitstring, r::256-bitstring, data::binary>>
      ) do
    {:ok, contexts, max_length, class, version_name} = Dicom.VariableItemsRequest.decode(data)

    {:ok, called_ae, calling_ae, r, contexts, max_length, class, version_name}
  end

  def encode_c_store_scp({:implicit, :little}, uid, rqid, stored_uid) do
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
