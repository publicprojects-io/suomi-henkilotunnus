defmodule PublicProjects.SuomiHenkilotunnusTest do
  use ExUnit.Case, async: true

  import PublicProjects.SuomiHenkilotunnus
  alias PublicProjects.SuomiHenkilotunnus

  doctest SuomiHenkilotunnus

  # The README's examples, run as doctests so that the README cannot drift from the code.
  doctest_file(Path.expand("../README.md", __DIR__))

  # Every worked example in spec/index.md, with its documented result.
  @worked [
    {"131052-308T", :ok},
    {"131052-308U", :checksum},
    {"311152-308T", :date},
    {"131052-001T", :structure},
    {"131052-308", :length},
    {"131052x308T", :characters},
    {"131052-308t", :characters},
    {"311280-888Y", :ok},
    {"131052+308T", :ok},
    {"131052U308T", :ok},
    {"290200A002C", :ok},
    {"290200+002C", :date},
    {"131052-001B", :structure},
    {"131052-900T", :structure},
    {"131052-308A", :checksum},
    {"§31052-308T", :characters}
  ]

  # Asserts the result of validate/1 for one value; :ok means valid, otherwise the kind.
  defp expect(value, :ok), do: assert(validate(value) == :ok)
  defp expect(value, kind), do: assert(validate(value) == {:error, kind})

  test "example is valid and every constructor agrees" do
    expect("131052-308T", :ok)
    assert valid?("131052-308T")
    assert {:ok, id} = parse("131052-308T")
    assert to_string(id) == compact("131052-308T")
    assert to_string(id) == "131052-308T"
    assert "#{id}" == "131052-308T"
    assert parse(compact("131052-308T")) == {:ok, id}
    assert parse!("131052-308T") == id
  end

  test "worked examples" do
    for {value, want} <- @worked do
      expect(value, want)
      assert valid?(value) == (want == :ok)

      case want do
        :ok -> assert parse(value) == {:ok, %SuomiHenkilotunnus{value: compact(value)}}
        kind -> assert parse(value) == {:error, kind}
      end
    end
  end

  test "compact is idempotent" do
    for {value, want} <- @worked do
      once = compact(value)
      assert compact(once) == once
      expect(once, want)
    end
  end

  test "validation is total" do
    chars = String.codepoints("131052-308T")

    for i <- 0..(length(chars) - 1), r <- ["é", "€", "𝟘", <<0>>, "a", "Z", "-", " "] do
      value = chars |> List.replace_at(i, r) |> Enum.join()
      assert validate(value) == :ok or match?({:error, _}, validate(value))
      assert is_binary(compact(value))
    end

    for i <- 0..(length(chars) - 2)//1, r <- ["é", "ß", "Ñ", "𝟘"] do
      value = Enum.join(Enum.take(chars, i)) <> r <> Enum.join(Enum.drop(chars, i + 2))
      assert validate(value) == :ok or match?({:error, _}, validate(value))
    end

    for n <- 0..39, c <- ["0", "9", "A", "é", "€", "§"] do
      value = String.duplicate(c, n)
      assert validate(value) == :ok or match?({:error, _}, validate(value))
    end

    # An invalid UTF-8 binary is a binary too.
    assert match?({:error, _}, validate(<<0xFF, 0xFE>>))
  end

  test "a non-binary argument is a FunctionClauseError" do
    assert_raise FunctionClauseError, fn -> apply(SuomiHenkilotunnus, :validate, [nil]) end
    assert_raise FunctionClauseError, fn -> apply(SuomiHenkilotunnus, :compact, [123]) end
  end

  test "errors name the rule and never echo the input" do
    assert validate("§31052-308T") == {:error, :characters}
    error = assert_raise SuomiHenkilotunnus.Error, fn -> parse!("§31052-308T") end
    assert error.kind == :characters
    assert Exception.message(error) == "characters that cannot appear in this identifier"
    refute String.contains?(Exception.message(error), "§")
    assert describe(:checksum) == "the check digit or check letter does not match"

    for kind <- [:characters, :length, :checksum, :date, :structure] do
      assert is_binary(describe(kind))
    end
  end

  # Scheme-specific cases, ported from the Rust crate's tests.

  test "covers prose example" do
    expect("311280-888Y", :ok)
  end

  test "checks century signs serial and leap year" do
    expect("131052+308T", :ok)
    expect("131052U308T", :ok)
    expect("290200A002C", :ok)
    expect("290200+002C", :date)
    expect("131052-001B", :structure)
    expect("131052-900T", :structure)
    expect("131052-308A", :checksum)
  end
end
