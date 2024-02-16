defmodule Dicom.VariableItemsRequest do
  def decode(data) do
    case Dicom.ApplicationContextName.decode(:flow, data) do
      {:ok, _, rest} ->
        decode_context(rest)
    end
  end

  def decode_context(data) do
    {:ok, presentation_contexts, data} = Dicom.PresentationContextsRequest.decode(data)
    {:ok, max_length, class, version_name} = Dicom.UserInformation.decode(data)
    {:ok, presentation_contexts, max_length, class, version_name}
  end
end
