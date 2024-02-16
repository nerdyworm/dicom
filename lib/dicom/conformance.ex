defmodule Dicom.Conformance do
  def supported(presentation_contexts) do
    supported(presentation_contexts, [], %{})
  end

  defp supported([], acc, map) do
    {:ok, Enum.reverse(acc), map}
  end

  defp supported([{pr_cid, abs, tss} | contexts], acc, map) do
    case supported_abstract_syntax(abs, tss) do
      :no ->
        supported(contexts, acc, map)

      {:yes, tss, tagged} ->
        supported(contexts, [{pr_cid, tss} | acc], Map.put(map, pr_cid, tagged))
    end
  end

  def supported_abstract_syntax(_, []) do
    :no
  end

  def supported_abstract_syntax(abs, [ts | tss]) do
    case supported_transfer_syntax(abs, ts) do
      :no ->
        supported_abstract_syntax(abs, tss)

      tagged ->
        {:yes, ts, tagged}
    end
  end

  # transfer syntaxes
  @implicit_little_endian "1.2.840.10008.1.2"
  @explicit_little_endian "1.2.840.10008.1.2.1"
  @explicit_big_endian "1.2.840.10008.1.2.2"

  # abstract syntaxes
  @verification "1.2.840.10008.1.1"
  @secondary_capture "1.2.840.10008.5.1.4.1.1.7"
  @ct_image_storage "1.2.840.10008.5.1.4.1.1.2"
  @mr_image_storage "1.2.840.10008.5.1.4.1.1.4"
  @grayscale_presentation_state "1.2.840.10008.5.1.4.1.1.11.1"
  @color_presentation_state "1.2.840.10008.5.1.4.1.1.11.2"

  def supported_transfer_syntax(abstract_syntax, transfer_syntax) do
    case {abstract_syntax, transfer_syntax} do
      {@verification, @implicit_little_endian} -> {:verification, {:implicit, :little}}
      {@verification, @explicit_little_endian} -> {:verification, {:explicit, :little}}
      {@verification, @explicit_big_endian} -> {:verification, {:explicit, :big}}
      {@secondary_capture, @implicit_little_endian} -> {:secondary_capture, {:implicit, :little}}
      {@secondary_capture, @explicit_little_endian} -> {:secondary_capture, {:explicit, :little}}
      {@secondary_capture, @explicit_big_endian} -> {:secondary_capture, {:explicit, :big}}
      {@ct_image_storage, @implicit_little_endian} -> {:image_storage, {:implicit, :little}}
      {@ct_image_storage, @explicit_little_endian} -> {:image_storage, {:explicit, :little}}
      {@ct_image_storage, @explicit_big_endian} -> {:image_storage, {:explicit, :big}}
      {@mr_image_storage, @implicit_little_endian} -> {:image_storage, {:implicit, :little}}
      {@mr_image_storage, @explicit_little_endian} -> {:image_storage, {:explicit, :little}}
      {@mr_image_storage, @explicit_big_endian} -> {:image_storage, {:explicit, :big}}
      {@grayscale_presentation_state, @implicit_little_endian} -> {:image_storage, {:implicit, :little}}
      {@grayscale_presentation_state, @explicit_little_endian} -> {:image_storage, {:explicit, :little}}
      {@grayscale_presentation_state, @explicit_big_endian} -> {:image_storage, {:explicit, :big}}
      {@color_presentation_state, @implicit_little_endian} -> {:image_storage, {:implicit, :little}}
      {@color_presentation_state, @explicit_little_endian} -> {:image_storage, {:explicit, :little}}
      {@color_presentation_state, @explicit_big_endian} -> {:image_storage, {:explicit, :big}}
      _ -> :no
    end
  end
end
