defmodule LuaTest do
  use ExUnit.Case

  test "lua" do
    context = %{}

    script = """
    function run(args)
      print(args)
    end
    """

    assert {:ok, nil} = Dicom.Lua.run(script, ["HELLO"], context)

    script = """
    function run(args)
      return "OK"
    end
    """

    assert {:ok, "OK"} = Dicom.Lua.run(script, [], context)
  end
end
