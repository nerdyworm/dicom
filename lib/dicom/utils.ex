defmodule Dicom.Utils do
  def split(data, at) when at >= 0 do
    size = byte_size(data)

    case at <= size do
      false ->
        :error

      true ->
        l = :binary.part(data, 0, at)
        r = :binary.part(data, at, size - at)
        {:ok, l, r}
    end
  end

  def split(_, _), do: :error

  def pad(item, 0) do
    case has_odd_length?(item) do
      true ->
        item <> <<0>>

      false ->
        item
    end
  end

  def pad(item, " ") do
    case has_odd_length?(item) do
      true ->
        item <> " "

      false ->
        item
    end
  end

  defp has_odd_length?(item) do
    byte_size(item) |> rem(2) == 1
  end

  def limit(item, max) when byte_size(item) > max do
    binary_part(item, 0, max)
  end

  def limit(item, _), do: item

  def trim(item) do
    item
    # Attempt to trim null characters
    |> String.trim_trailing("\u0000")
    # This will trim trailing whitespace
    |> String.trim_trailing()
  end
end
