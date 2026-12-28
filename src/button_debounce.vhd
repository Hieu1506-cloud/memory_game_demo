-- Four synchronized, debounced buttons with one clock-wide press pulses.
library ieee;
use ieee.std_logic_1164.all;

entity button_debounce is
    generic (STABLE_CYCLES : positive := 1000000); -- 10 ms at 100 MHz
    port (
        clk100    : in  std_logic;
        rst       : in  std_logic;
        btn_raw   : in  std_logic_vector(3 downto 0);
        btn_pulse : out std_logic_vector(3 downto 0)
    );
end entity;

architecture rtl of button_debounce is
    type counter_array_t is array (0 to 3) of integer range 0 to STABLE_CYCLES-1;
    signal counters : counter_array_t := (others => 0);
    signal sync1 : std_logic_vector(3 downto 0) := (others => '0');
    signal sync2 : std_logic_vector(3 downto 0) := (others => '0');
    signal stable : std_logic_vector(3 downto 0) := (others => '0');
    signal pulse  : std_logic_vector(3 downto 0) := (others => '0');
begin
    btn_pulse <= pulse;
    process (clk100)
    begin
        if rising_edge(clk100) then
            if rst = '1' then
                sync1 <= (others => '0');
                sync2 <= (others => '0');
                stable <= (others => '0');
                pulse <= (others => '0');
                counters <= (others => 0);
            else
                sync1 <= btn_raw;
                sync2 <= sync1;
                pulse <= (others => '0');
                for i in 0 to 3 loop
                    if sync2(i) = stable(i) then
                        counters(i) <= 0;
                    elsif counters(i) = STABLE_CYCLES - 1 then
                        stable(i) <= sync2(i);
                        counters(i) <= 0;
                        if sync2(i) = '1' then
                            pulse(i) <= '1';
                        end if;
                    else
                        counters(i) <= counters(i) + 1;
                    end if;
                end loop;
            end if;
        end if;
    end process;
end architecture;
