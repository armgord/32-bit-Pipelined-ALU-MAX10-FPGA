-- self-checking testbench for Add32
-- the expected result is made bit by bit with full adder equations, the same
-- way the old schematic did it, so it also checks that old and new match

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity tb_add32 is
end tb_add32;

architecture sim of tb_add32 is
  constant NUM_RANDOM : integer := 10000;

  signal A, B, Sum : std_logic_vector(31 downto 0) := (others => '0');
  signal Cin, Cout : std_logic := '0';
begin

  dut : entity work.Add32
    port map (A => A, B => B, Cin => Cin, Sum => Sum, Cout => Cout);

  process
    variable seed1, seed2 : positive := 42;
    variable errors       : integer := 0;
    variable tests        : integer := 0;

    -- random 32 bits, made from two 16-bit halves
    impure function random32 return std_logic_vector is
      variable r      : real;
      variable hi, lo : integer;
    begin
      uniform(seed1, seed2, r);
      hi := integer(floor(r * 65536.0));
      uniform(seed1, seed2, r);
      lo := integer(floor(r * 65536.0));
      return std_logic_vector(to_unsigned(hi, 16)) & std_logic_vector(to_unsigned(lo, 16));
    end function;

    procedure check(x, y : std_logic_vector(31 downto 0); c : std_logic) is
      variable carry : std_logic;
      variable s     : std_logic_vector(31 downto 0);
    begin
      A   <= x;
      B   <= y;
      Cin <= c;
      wait for 10 ns;

      carry := c;
      for i in 0 to 31 loop
        s(i)  := x(i) xor y(i) xor carry;
        carry := (x(i) and y(i)) or (carry and (x(i) xor y(i)));
      end loop;

      tests := tests + 1;
      if Sum /= s or Cout /= carry then
        errors := errors + 1;
        report "wrong result in test " & integer'image(tests) severity warning;
      end if;
    end procedure;

  begin
    -- corner cases, with cin = 0 and cin = 1
    for i in 0 to 1 loop
      if i = 1 then Cin <= '1'; else Cin <= '0'; end if;
      wait for 1 ns;
      check(x"00000000", x"00000000", Cin);
      check(x"FFFFFFFF", x"00000000", Cin);  -- carry goes through all the bits
      check(x"FFFFFFFF", x"00000001", Cin);
      check(x"FFFFFFFF", x"FFFFFFFF", Cin);
      check(x"7FFFFFFF", x"00000001", Cin);
      check(x"80000000", x"80000000", Cin);
      check(x"AAAAAAAA", x"55555555", Cin);
      check(x"0000FFFF", x"00000001", Cin);
    end loop;

    for i in 1 to NUM_RANDOM loop
      if i mod 2 = 0 then
        check(random32, random32, '0');
      else
        check(random32, random32, '1');
      end if;
    end loop;

    if errors = 0 then
      report "PASS: " & integer'image(tests) & " tests" severity note;
    else
      report "FAIL: " & integer'image(errors) & " of " & integer'image(tests) severity error;
    end if;
    wait;
  end process;
end sim;
