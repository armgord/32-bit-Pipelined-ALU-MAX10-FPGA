-- 32-bit adder, same ports as the old Add32 schematic
-- the old one was made of xor/and/or gates, so quartus built every carry
-- out of normal logic cells. with "+" quartus uses the fast carry chain
-- that the fpga already has between logic cells.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity Add32 is
  port (
    A    : in  std_logic_vector(31 downto 0);
    B    : in  std_logic_vector(31 downto 0);
    Cin  : in  std_logic;
    Sum  : out std_logic_vector(31 downto 0);
    Cout : out std_logic
  );
end Add32;

architecture rtl of Add32 is
  -- one extra bit on the left to keep the carry out,
  -- and one extra bit on the right to bring the carry in
  signal a_ext : unsigned(33 downto 0);
  signal b_ext : unsigned(33 downto 0);
  signal total : unsigned(33 downto 0);
begin

  -- the right bit is 1 + cin, so it makes a carry only when cin = 1
  a_ext <= unsigned('0' & A & '1');
  b_ext <= unsigned('0' & B & Cin);

  total <= a_ext + b_ext;

  Sum  <= std_logic_vector(total(32 downto 1));
  Cout <= total(33);

end rtl;
