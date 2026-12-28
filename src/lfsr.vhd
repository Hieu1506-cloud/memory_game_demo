-- Free-running 16-bit maximal-length LFSR.
-- Do not reset with SW0: the restart time changes the pseudorandom sequence.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity lfsr is
    port (
        clk100 : in  std_logic;
        value  : out unsigned(15 downto 0)
    );
end entity;

architecture rtl of lfsr is
    -- Nonzero initialization is supported by Artix-7 configuration.
    signal q : unsigned(15 downto 0) := x"ACE1";
begin
    process (clk100)
    begin
        if rising_edge(clk100) then
            q <= q(14 downto 0) & (q(15) xor q(13) xor q(12) xor q(10));
        end if;
    end process;
    value <= q;
end architecture;
