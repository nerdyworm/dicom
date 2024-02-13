defmodule Dicom.SocketServer do
  use GenServer

  defmodule State do
    defstruct socket: nil, buffer: <<>>, blob: <<>>, request_uid: nil, request_id: nil, affected_uid: nil, verify: false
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
    {:ok, called_ae, calling_at, r, contexts, _rest} = decode(nil, pdu)

    supported_contexts = [{1, "1.2.840.10008.1.2.1"}]

    response =
      Dicom.AssociateAc.encode(
        called_ae,
        calling_at,
        r,
        supported_contexts,
        64384,
        "1.2.276.0.7230010.3.0.3.6.4",
        "dicom-ex"
      )

    :gen_tcp.send(state.socket, response)
    # TODO fix this verify stuff
    %State{state | verify: contexts == [{1, "1.2.840.10008.1.1", ["1.2.840.10008.1.2"]}]}
  end

  def handle_pdu({:ok, 4, pdu}, %{verify: true} = state) do
    case Dicom.PDataTf.decode(pdu) do
      {:ok, [{pr_cid, true, true, raw}], _rest} ->
        new_blob = <<state.blob::binary, raw::binary>>
        data = Dicom.DataElements.decode({:implicit, :little}, new_blob)

        %{
          {0x0, 0x0002} => request_uid,
          {0x0, 0x0110} => request_id
        } = Dicom.DataElements.elements_to_map(data)

        response = Dicom.CEchoScp.encode({:implicit, :little}, request_uid, request_id)

        item = %{
          pr_cid: pr_cid,
          is_last: true,
          is_command: true,
          pdv_data: response
        }

        response = Dicom.PDataTf.encode(item)

        :gen_tcp.send(state.socket, response)
        %State{state | blob: <<>>}

      {:ok, [{_, false, false, raw}], _rest} ->
        %State{state | blob: <<state.blob::binary, raw::binary>>}
    end
  end

  def handle_pdu({:ok, 4, pdu}, state) do
    case Dicom.PDataTf.decode(pdu) do
      {:ok, [{pr_cid, true, true, raw}], _rest} ->
        dbg(pr_cid)
        new_blob = <<state.blob::binary, raw::binary>>
        data = Dicom.DataElements.decode({:implicit, :little}, new_blob)

        %{
          {0x0, 0x02} => request_uid,
          {0x0, 0x0110} => request_id,
          {0x0, 0x1000} => affected_uid
        } = Dicom.DataElements.elements_to_map(data)

        %State{state | blob: <<>>, request_uid: request_uid, request_id: request_id, affected_uid: affected_uid}

      {:ok, [{_, false, false, raw}], _rest} ->
        IO.puts(" false false")
        %State{state | blob: <<state.blob::binary, raw::binary>>}

      {:ok, [{pr_cid, true, false, raw}], _rest} ->
        ## file is compelted, we should do cloud things here
        ## file is compelted, we should do cloud things here
        File.write!("/tmp/out", <<state.blob::binary, raw::binary>>)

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
        :gen_tcp.send(state.socket, response)
        %State{state | blob: <<>>}
    end
  end

  def handle_pdu({:ok, 5, pdu}, state) do
    {:ok, r, _rest} = Dicom.ReleaseRequest.decode(pdu)

    response = Dicom.ReleaseResponse.encode(r)
    :gen_tcp.send(state.socket, response)
    state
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

  def decode(flow, <<0x01, _::size(8), _length::size(32), data::binary>>) do
    decode_called_and_calling(flow, data)
  end

  def decode_called_and_calling(
        _flow,
        <<_::16, _::16, called_ae::128-bitstring, calling_ae::128-bitstring, r::256-bitstring, data::binary>>
      ) do
    {:ok, contexts, rest} = Dicom.VariableItemsRequest.decode(data)
    {:ok, called_ae, calling_ae, r, contexts, rest}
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
