defmodule Flatbuffer.Schema.TypeAliasesTest do
  @moduledoc """
  flatc accepts the sized scalar names as aliases for the canonical ones
  (`int8` for `byte`, `int32` for `int`, `uint32` for `uint`, `float64` for
  `double`, …). Schemas in the wild use them — freenet-stdlib's schemas use
  `uint32` in seven fields — and an alias must resolve to its canonical type so
  that sizes, alignment, defaults and generated code are identical.
  """

  use ExUnit.Case,
    parameterize: [
      %{alias: "int8", canonical: :byte},
      %{alias: "uint8", canonical: :ubyte},
      %{alias: "int16", canonical: :short},
      %{alias: "uint16", canonical: :ushort},
      %{alias: "int32", canonical: :int},
      %{alias: "uint32", canonical: :uint},
      %{alias: "int64", canonical: :long},
      %{alias: "uint64", canonical: :ulong},
      %{alias: "float32", canonical: :float},
      %{alias: "float64", canonical: :double}
    ]

  alias Flatbuffer.Schema

  test "a scalar alias resolves to the canonical type in a table field",
       %{alias: alias_name, canonical: canonical} do
    schema = """
    table Table {
      v: #{alias_name};
    }

    root_type Table;
    """

    assert {:ok,
            %Schema{
              entities: %{
                "Table" =>
                  {:table,
                   %{
                     fields: {{:v, {^canonical, %{default: 0}}}},
                     field_ids: %{"v" => 0}
                   }}
              },
              root_type: {:table, %{name: "Table"}}
            }} = Schema.from_string(schema)
  end

  test "a scalar alias resolves in a struct member",
       %{alias: alias_name, canonical: canonical} do
    schema = """
    struct S {
      v: #{alias_name};
    }

    table Table {
      s: S;
    }

    root_type Table;
    """

    assert {:ok, %Schema{entities: %{"S" => {:struct, %{members: [{:v, ^canonical}]}}}}} =
             Schema.from_string(schema)
  end

  test "a scalar alias resolves inside a vector",
       %{alias: alias_name, canonical: canonical} do
    schema = """
    table Table {
      v: [#{alias_name}];
    }

    root_type Table;
    """

    assert {:ok,
            %Schema{
              entities: %{
                "Table" => {:table, %{fields: {{:v, {:vector, {^canonical, %{default: 0}}}}}}}
              }
            }} = Schema.from_string(schema)
  end

  test "a scalar alias accepts an explicit default",
       %{alias: alias_name, canonical: canonical} do
    schema = """
    table Table {
      v: #{alias_name} = 7;
    }

    root_type Table;
    """

    assert {:ok,
            %Schema{
              entities: %{"Table" => {:table, %{fields: {{:v, {^canonical, %{default: 7}}}}}}}
            }} = Schema.from_string(schema)
  end

  test "a type name that only looks like an alias is still an undefined type" do
    schema = """
    table Table {
      v: uint24;
    }

    root_type Table;
    """

    assert {:error, {:type_not_found, "uint24"}} = Schema.from_string(schema)
  end
end
