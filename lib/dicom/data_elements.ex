defmodule Dicom.DataElements do
  defmodule Element do
    defstruct group: nil, element: nil, vr: nil, value: nil
  end

  def encode(elements) when is_map(elements) do
    encode(Map.to_list(elements))
  end

  def encode(elements) when is_list(elements) do
    elements = Enum.sort(elements)
    # extract extra?
    encode(elements, <<>>)
  end

  def encode([], acc) do
    acc
  end

  def encode([{{group, element, vr}, value} | rest], acc) do
    encoded = encode(group, element, vr, value)
    encode(rest, <<acc::binary, encoded::binary>>)
  end

  def encode(group, element, "UI", data) do
    encode_common(group, element, "UI", Dicom.VrCommon.encode_limit(data, 64, 0))
  end

  def encode(group, element, "US", data) do
    encode_common(group, element, "US", <<data::16-little>>)
  end

  def encode(group, element, "UL", data) do
    encode_common(group, element, "UL", <<data::32-little>>)
  end

  # imlicity, no vr encoding
  def encode_common(group, element, _, data) do
    nb_bytes = byte_size(data)
    <<group::16-little, element::16-little, nb_bytes::32-little, data::binary>>
  end

  def elements_to_map(elements) when is_list(elements) do
    Enum.map(elements, fn %{group: group, element: element, value: value} = e ->
      {{group, element}, value}
    end)
    |> Enum.into(%{})
  end

  # command group is always implicit little or something
  def decode(encoding, data) when is_tuple(encoding) and is_binary(data) do
    decode(encoding, data, [])
  end

  def decode(_, <<>>, acc) do
    acc
  end

  def decode({:implicit, :little}, <<group::little-16, element::little-16, rest::binary>>, acc) do
    vr = Dicom.DataElementsDb.get(group, element)
    decode({:implicit, :little}, group, element, vr, rest, acc)
  end

  def decode({a, :little}, group, element, "UL", <<_::32, value::little-unsigned-32, rest::binary>>, acc) do
    element = %Element{group: group, element: element, vr: "UL", value: value}
    decode({a, :little}, rest, [element | acc])
  end

  def decode({a, :little}, group, element, "UI", <<length::little-unsigned-32, value::binary-size(length), rest::binary>>, acc) do
    value = Dicom.Utils.trim(value)
    element = %Element{group: group, element: element, vr: "UI", value: value}
    decode({a, :little}, rest, [element | acc])
  end

  def decode({a, :little}, group, element, "US", <<_::little-unsigned-32, value::little-unsigned-16, rest::binary>>, acc) do
    element = %Element{group: group, element: element, vr: "US", value: value}
    decode({a, :little}, rest, [element | acc])
  end
end

defimpl Inspect, for: Dicom.DataElements.Element do
  def inspect(struct, _opts) do
    "(#{Integer.to_string(struct.group, 16)},#{Integer.to_string(struct.element, 16)}) [#{struct.vr}] #{inspect(struct.value)}"
  end
end
