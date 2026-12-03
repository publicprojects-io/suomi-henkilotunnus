defmodule PublicProjects.SuomiHenkilotunnus do
  @moduledoc ~S"""
  Validates the Personal Identity Code (HETU) of Finland (Henkilötunnus (HETU)).

  Eleven characters of the form DDMMYYCZZZQ: DDMMYY is the date of birth, C is the century sign (+
  for 1800–1899, - for 1900–1999, A for 2000–2099), ZZZ is the individual number (odd for males
  and even for females; for people born in Finland the range is 002–899), and Q is the check
  character (a digit or letter from a defined alphabet). Example: 311280-888Y.

  DDMMYY, a century sign (+ for the 1800s; - and U to Y for the 1900s; A to F for the 2000s), a
  three-digit individual number (002 to 899) and a check character: the nine digits DDMMYYZZZ as a
  number modulo 31, looked up in 0123456789ABCDEFHJKLMNPRSTUVWXY. Letters are upper case; nothing
  is re-cased.

  The rules are tried in order and the first one broken is reported:

  * `:characters`: a character outside the identifier's alphabet, such as a letter where only
    digits belong, a lower-case letter, or a symbol.
  * `:length`: too few or too many characters once separators are removed.
  * `:date`: the embedded date of birth is not a real calendar date.
  * `:structure`: a rule of the scheme is broken, such as an unassigned prefix, a reserved block,
    a region code that does not exist, or a serial that is never issued.
  * `:checksum`: the check digit or check letter does not match the rest of the number, which
    usually means a typing mistake.

  Nothing is repaired: a value is never trimmed to length, padded, re-cased or guessed. A value
  that passes is well formed; it does not prove that the identifier was issued.

  ## Examples

      iex> PublicProjects.SuomiHenkilotunnus.validate("131052-308T")
      :ok
      iex> PublicProjects.SuomiHenkilotunnus.validate("§31052-308T")
      {:error, :characters}
      iex> PublicProjects.SuomiHenkilotunnus.compact("131052-308T")
      "131052-308T"

  This module is the Elixir twin of the Rust crate `suomi-henkilotunnus`: same rules, same error
  kinds, same worked examples. The contract is in `spec/index.md`.
  """

  @enforce_keys [:value]
  defstruct [:value]

  @typedoc """
  A Personal Identity Code (HETU) (Finland) that has passed `validate/1`, held in its compact
  form. Make one with `parse/1` or `parse!/1`; two spellings of one identifier give equal structs.
  """
  @type t :: %__MODULE__{value: String.t()}

  @typedoc """
  Why an identifier failed validation: which rule it broke. The kinds are the same in every
  identifier package of this family, and match the Rust crates' `Error` variants:

  * `:characters`: Characters that cannot appear in this identifier. For this identifier: a
    character outside the identifier's alphabet, such as a letter where only digits belong, a
    lower-case letter, or a symbol.
  * `:length`: The wrong number of characters. For this identifier: too few or too many characters
    once separators are removed.
  * `:checksum`: The check digit or check letter does not match. For this identifier: the check
    digit or check letter does not match the rest of the number, which usually means a typing
    mistake.
  * `:date`: An embedded date of birth that is not a real calendar date. For this identifier: the
    embedded date of birth is not a real calendar date.
  * `:structure`: Another structural rule of the scheme (an unassigned prefix, a reserved block,
    an impossible serial). For this identifier: a rule of the scheme is broken, such as an
    unassigned prefix, a reserved block, a region code that does not exist, or a serial that is
    never issued.
  """
  @type kind :: :characters | :length | :checksum | :date | :structure

  defmodule Error do
    @moduledoc """
    Raised by `PublicProjects.SuomiHenkilotunnus.parse!/1` when a value fails validation. The
    `:kind` field is the rule broken; the message is
    `PublicProjects.SuomiHenkilotunnus.describe(kind)` and never contains any part of the input,
    so it is safe to log.
    """
    defexception [:kind]

    @type t :: %__MODULE__{kind: PublicProjects.SuomiHenkilotunnus.kind()}

    @impl true
    def message(%__MODULE__{kind: kind}), do: PublicProjects.SuomiHenkilotunnus.describe(kind)
  end

  @doc ~S"""
  Validates a Personal Identity Code (HETU) (Finland). The value is first reduced to its compact
  form; the rules then run in order and the first one broken is returned as `{:error, kind}`.
  Returns `:ok` when every rule passes. A passing value is well formed; it is not proof that the
  identifier was issued.

  ## Examples

      iex> PublicProjects.SuomiHenkilotunnus.validate("131052-308T")
      :ok
      iex> PublicProjects.SuomiHenkilotunnus.validate("§31052-308T")
      {:error, :characters}
  """
  @spec validate(String.t()) :: :ok | {:error, kind()}
  def validate(value) when is_binary(value) do
    # Separators are removed first, then the identifier's own rules run on what remains.
    validate_compact(compact_unchecked(value))
  end

  @doc ~S"""
  Returns `true` when `validate/1` accepts the identifier.

  ## Examples

      iex> PublicProjects.SuomiHenkilotunnus.valid?("131052-308T")
      true
      iex> PublicProjects.SuomiHenkilotunnus.valid?("")
      false
  """
  @spec valid?(String.t()) :: boolean()
  def valid?(value) when is_binary(value), do: validate(value) == :ok

  @doc ~S"""
  Returns the form that is validated and stored. The identifier as the validator reads it:
  separators removed (removes spaces only, because "-" is a century sign); nothing else is
  touched. It never fails: validation, not normalization, decides whether a value is acceptable.
  Applying it twice gives the same result as applying it once.

  ## Examples

      iex> PublicProjects.SuomiHenkilotunnus.compact("131052-308T")
      "131052-308T"
  """
  @spec compact(String.t()) :: String.t()
  def compact(value) when is_binary(value), do: compact_unchecked(value)

  @doc ~S"""
  Returns the fixed, lower-case description of an error kind, the same text as the Rust crate's
  `Display`. It never contains any part of the input.

  ## Examples

      iex> PublicProjects.SuomiHenkilotunnus.describe(:checksum)
      "the check digit or check letter does not match"
  """
  @spec describe(kind()) :: String.t()
  def describe(:characters), do: "characters that cannot appear in this identifier"

  def describe(:length), do: "the wrong number of characters"

  def describe(:checksum), do: "the check digit or check letter does not match"

  def describe(:date), do: "an embedded date that is not a real calendar date"

  def describe(:structure), do: "a structural rule of the scheme is broken"

  @doc ~S"""
  Validates the identifier and keeps its compact form in a `PublicProjects.SuomiHenkilotunnus` struct.

  ## Examples

      iex> PublicProjects.SuomiHenkilotunnus.parse("131052-308T")
      {:ok, %PublicProjects.SuomiHenkilotunnus{value: "131052-308T"}}
      iex> PublicProjects.SuomiHenkilotunnus.parse("§31052-308T")
      {:error, :characters}
  """
  @spec parse(String.t()) :: {:ok, t()} | {:error, kind()}
  def parse(value) when is_binary(value) do
    case validate(value) do
      :ok -> {:ok, %__MODULE__{value: compact_unchecked(value)}}
      {:error, kind} -> {:error, kind}
    end
  end

  @doc ~S"""
  Like `parse/1`, but returns the struct itself and raises `PublicProjects.SuomiHenkilotunnus.Error` when the value
  is not valid.

  ## Examples

      iex> to_string(PublicProjects.SuomiHenkilotunnus.parse!("131052-308T"))
      "131052-308T"
      iex> PublicProjects.SuomiHenkilotunnus.parse!("§31052-308T")
      ** (PublicProjects.SuomiHenkilotunnus.Error) characters that cannot appear in this identifier
  """
  @spec parse!(String.t()) :: t()
  def parse!(value) when is_binary(value) do
    case parse(value) do
      {:ok, id} -> id
      {:error, kind} -> raise Error, kind: kind
    end
  end

  defimpl String.Chars do
    def to_string(%{value: value}), do: value
  end

  # -------------------------------------------------------------------------------------------
  # The validator. It receives the compact form and applies the scheme's rules in order,
  # returning the first rule broken as {:error, kind}, or :ok when every rule passes. It
  # returns exactly what the Rust crate's validator returns for the same input.

  defp validate_compact(s) do
    # Work on bytes so single positions can be matched directly.
    # Expected shape: eleven characters; positions 1-6 digits (DDMMYY); position 7 a century
    # sign (+, -, A-F, or U-Y, the extra 1900s signs introduced in 2023); positions 8-10
    # digits (individual number); position 11 a digit or upper-case check character.
    shape =
      case s do
        <<dmy::binary-size(6), sign, ind::binary-size(3), last>> ->
          Enum.all?(:binary.bin_to_list(s), &(&1 < 128)) and is_digits(dmy) and
            (sign in [?+, ?-] or sign in ?A..?F or sign in ?U..?Y) and is_digits(ind) and
            (last in ?0..?9 or last in ?A..?Z)

        _ ->
          false
      end

    # A string of the right length (in characters) has a wrong character somewhere, so it is
    # reported as Characters; any other length is Length.
    if not shape do
      if length(String.codepoints(s)) == 11, do: {:error, :characters}, else: {:error, :length}
    else
      <<_::binary-size(6), sign, _::binary-size(3), last>> = s
      # The century sign in position 7: + is the 1800s, A-F the 2000s, - and U-Y the 1900s.
      century =
        cond do
          sign == ?+ -> 1800
          sign in ?A..?F -> 2000
          true -> 1900
        end

      # Positions 8-10 are the individual number: 002-899 for ordinary numbers (odd for men,
      # even for women). 000 and 001 are unused and 900-999 are temporary numbers (Structure).
      serial = field(binary_part(s, 7, 3))

      cond do
        # Positions 5-6 year, 3-4 month, 1-2 day; the full date must exist (else Date).
        not is_calendar_date(
          century + field(binary_part(s, 4, 2)),
          field(binary_part(s, 2, 2)),
          field(binary_part(s, 0, 2))
        ) ->
          {:error, :date}

        serial not in 2..899 ->
          {:error, :structure}

        true ->
          # The check is computed on the nine digits DDMMYYZZZ read as one number, with the
          # century sign left out.
          n = number(binary_part(s, 0, 6) <> binary_part(s, 7, 3))
          # The 31 check characters: the digits and the letters A-Y without G, I, O, Q and Z,
          # which are left out because they are easily confused with other characters.
          table = "0123456789ABCDEFHJKLMNPRSTUVWXY"
          # The remainder modulo 31 picks the character (it is always below 31, so the fallback
          # to 0 is never used).
          index = rem(n, 31)
          # Position 11 must be that character; otherwise Checksum.
          if :binary.at(table, index) == last, do: :ok, else: {:error, :checksum}
      end
    end
  end

  defp compact_unchecked(value) do
    # Only spaces are removed: "-" and "+" are century signs and must stay in the value.
    :binary.replace(value, " ", "", [:global])
  end

  # -------------------------------------------------------------------------------------------
  # Private helpers. Each identifier package carries its own copy of the helpers it uses, so
  # the packages share no code and have no dependencies.

  # True when `s` is non-empty and every byte is an ASCII digit.
  defp is_digits(s) do
    s != "" and Enum.all?(:binary.bin_to_list(s), &(&1 in ?0..?9))
  end

  # The decimal value of an all-digit string; long input saturates at 2^64 - 1, as Rust's u64.
  defp number(s) do
    for <<b <- s>>, reduce: 0 do
      n -> min(n * 10 + rem(b + 208, 256), 18_446_744_073_709_551_615)
    end
  end

  # The decimal value of a short all-digit field (a day, a month, a year); saturates at 2^32 - 1.
  defp field(s) do
    min(number(s), 4_294_967_295)
  end

  # True when year, month (1 to 12) and day name a real calendar day; the year is a full year.
  defp is_calendar_date(year, month, day) do
    leap = (rem(year, 4) == 0 and rem(year, 100) != 0) or rem(year, 400) == 0

    last =
      case month do
        m when m in [1, 3, 5, 7, 8, 10, 12] -> 31
        m when m in [4, 6, 9, 11] -> 30
        2 -> if leap, do: 29, else: 28
        _ -> 0
      end

    day >= 1 and day <= last
  end
end
