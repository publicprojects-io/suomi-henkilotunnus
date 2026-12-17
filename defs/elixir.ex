# ==== suomi-henkilotunnus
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
# TESTS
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
