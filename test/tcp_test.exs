defmodule TcpTest do
  use ExUnit.Case

  test "running socket server" do
    spawn_link(fn ->
      :timer.sleep(500)

      System.cmd("dcmsend", ["localhost", "11111", "test/fixtures/test.dcm", "test/fixtures/test2.dcm"], into: IO.stream(:stdio, :line))
      # System.cmd("echoscu", ["localhost", "11111"], into: IO.stream(:stdio, :line))
    end)

    TcpServer.start(11111)
  end
end
