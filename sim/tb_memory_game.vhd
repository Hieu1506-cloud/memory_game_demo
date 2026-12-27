-- Logic-only testbench; deliberately uses a short card-reveal duration.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_memory_game is
end entity;

architecture tb of tb_memory_game is
    signal clk  : std_logic := '0';
    signal rst  : std_logic := '1';
    signal keys : std_logic_vector(3 downto 0) := (others => '0');
    signal cursor  : integer range 0 to 15;
    signal opened  : std_logic_vector(15 downto 0);
    signal matched : std_logic_vector(15 downto 0);
    signal pairs   : unsigned(3 downto 0);
    signal won     : std_logic;
begin
    clk <= not clk after 5 ns;

    dut: entity work.memory_game
        generic map (HOLD_CYCLES => 8)
        port map (clk100 => clk, rst => rst, btn_pulse => keys,
                  cursor_pos => cursor, open_mask => opened,
                  matched_mask => matched, pairs_found => pairs, win => won);

    stimulus: process
        procedure press(constant key_index : in natural) is
        begin
            wait until falling_edge(clk);
            keys(key_index) <= '1';
            wait until falling_edge(clk);
            keys(key_index) <= '0';
            wait for 1 ns;
        end procedure;
    begin
        wait for 35 ns;
        wait until falling_edge(clk);
        rst <= '0';
        wait for 11 ns;
        assert cursor = 0 report "Reset cursor should be 0" severity failure;

        -- WRONG pair: index 0 = card 0, index 1 = card 1.
        press(3);  -- choose first card 0
        assert opened(0) = '1' report "First card not revealed" severity failure;
        press(1);  -- right to index 1
        assert cursor = 1 report "Right key failed" severity failure;
        press(3);  -- choose second card 1
        assert opened(1) = '1' report "Second card not revealed" severity failure;
        wait for 110 ns;
        assert matched = x"0000" report "Wrong pair was marked matched" severity failure;
        assert opened = x"0000" report "Wrong pair did not hide" severity failure;
        assert to_integer(pairs) = 0 report "Pair count after mismatch is wrong" severity failure;

        -- CORRECT pair: index 0 and index 11 both carry card ID 0.
        press(0);  -- left to index 0
        assert cursor = 0 report "Left key failed" severity failure;
        press(3);  -- first index 0
        press(1);
        press(1);
        press(1);  -- index 3
        press(2);
        press(2);  -- index 11
        assert cursor = 11 report "Cursor should be at card 11" severity failure;
        press(3);
        wait for 110 ns;
        assert matched(0) = '1' and matched(11) = '1'
            report "Correct pair was not retained" severity failure;
        assert to_integer(pairs) = 1 report "Expected one solved pair" severity failure;
        assert won = '0' report "Win asserted too early" severity failure;

        report "PASS: mismatch hides, matching cards remain, score updates" severity note;
        wait;
    end process;
end architecture;
