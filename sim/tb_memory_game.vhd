-- V2 testbench (Vivado array index fix): checks the actual shuffled layout, not fixed card indices.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.memory_pkg.all;

entity tb_memory_game is
end entity;

architecture tb of tb_memory_game is
    signal clk     : std_logic := '0';
    signal rst     : std_logic := '1';
    signal keys    : std_logic_vector(3 downto 0) := (others => '0');
    signal cursor  : integer range 0 to 15;
    signal opened, matched : std_logic_vector(15 downto 0);
    signal pairs   : unsigned(3 downto 0);
    signal won, ready : std_logic;
    signal layout  : card_map_t;
    signal done    : boolean := false;

    -- Sample an interior pixel outside the digit/border of the selected card.
    signal sample_x : integer range 0 to 799;
    signal sample_y : integer range 0 to 524;
    signal r, g, b : std_logic_vector(3 downto 0);
    type color_table_t is array (0 to 7) of std_logic_vector(11 downto 0);
    constant FACE_COLOR : color_table_t :=
        (x"E43", x"3BE", x"FD3", x"A5F", x"3D6", x"F7A", x"E92", x"5DD");
begin
    clk <= not clk after 5 ns when not done else '0';

    dut: entity work.memory_game
        generic map (HOLD_CYCLES => 8)
        port map (clk100 => clk, rst => rst, btn_pulse => keys,
                  cursor_pos => cursor, open_mask => opened,
                  matched_mask => matched, pairs_found => pairs, win => won,
                  card_layout => layout, ready => ready);

    sample_x <= 118 + (cursor mod 4) * 104 + 10;
    sample_y <= 45 + (cursor / 4) * 102 + 10;
    renderer: entity work.game_renderer
        port map (pixel_x => sample_x, pixel_y => sample_y, video_on => '1',
                  card_layout => layout, cursor_pos => cursor,
                  open_mask => opened, matched_mask => matched, pairs_found => pairs,
                  win => won, vga_r => r, vga_g => g, vga_b => b);

    stimulus: process
        type counts_t is array (0 to 7) of integer;
        subtype card_index_t is integer range 0 to 15;
        variable first_layout : card_map_t;
        variable current_layout : card_map_t;
        variable wrong_index : integer range 0 to 15;
        variable a, c : card_index_t := 0;
        variable found : natural range 0 to 16 := 0;
        variable expected_mask : std_logic_vector(15 downto 0) := (others => '0');

        procedure press(constant key_index : in natural) is
        begin
            wait until falling_edge(clk);
            keys(key_index) <= '1';
            wait until falling_edge(clk);
            keys(key_index) <= '0';
            wait for 1 ns;
        end procedure;

        procedure move_to(constant target : in card_index_t) is
        begin
            -- Right wraps within a row; down wraps from row 3 to row 0.
            for k in 1 to 4 loop
                if cursor / 4 /= target / 4 then
                    press(2);
                end if;
            end loop;
            for k in 1 to 4 loop
                if cursor mod 4 /= target mod 4 then
                    press(1);
                end if;
            end loop;
            assert cursor = target report "Cursor movement failed" severity failure;
        end procedure;

        procedure validate_deck(constant cards : in card_map_t) is
            variable count : counts_t := (others => 0);
        begin
            for i in cards'range loop
                count(cards(i)) := count(cards(i)) + 1;
            end loop;
            for id in count'range loop
                assert count(id) = 2 report "Deck must contain exactly two of every ID" severity failure;
            end loop;
        end procedure;

        procedure restart(constant reset_time : in time) is
        begin
            wait until falling_edge(clk);
            rst <= '1';
            wait for reset_time;
            wait until falling_edge(clk);
            assert ready = '0' report "Ready high during reset" severity failure;
            assert matched = x"0000" and opened = x"0000" and pairs = 0 and won = '0'
                report "Reset did not clear game" severity failure;
            rst <= '0';
            -- Give an input during SHUFFLE: it must be ignored.
            press(3);
            if ready /= '1' then
                wait until ready = '1' for 20 us;
            end if;
            wait for 1 ns;
            assert ready = '1' report "Shuffle timed out" severity failure;
            assert cursor = 0 and opened = x"0000" and matched = x"0000" and pairs = 0
                report "New board did not start hidden and at cursor 0" severity failure;
            assert won = '0' report "Win flag not reset" severity failure;
            validate_deck(layout);
        end procedure;

        procedure check_face(constant i : in card_index_t) is
        begin
            wait for 1 ns;
            assert (r & g & b) = FACE_COLOR(layout(i))
                report "Renderer does not use the game layout" severity failure;
        end procedure;
    begin
        restart(50 ns);
        first_layout := layout;
        assert first_layout /= INITIAL_CARD_MAP
            report "Initial shuffle did not change layout" severity failure;
        report "PASS: shuffled board has eight valid pairs" severity note;

        -- Mismatch: choose an actual nonmatching card from the shuffled deck.
        wrong_index := 1;
        for i in 1 to 15 loop
            if layout(i) /= layout(0) then
                wrong_index := i;
                exit;
            end if;
        end loop;
        press(3);
        assert opened(0) = '1' report "First card not revealed" severity failure;
        check_face(0);
        -- Selecting the same card again must not count as a pair.
        press(3);
        assert opened = x"0001" and pairs = 0
            report "Same-card selection incorrectly accepted" severity failure;
        move_to(wrong_index);
        press(3);
        assert opened(wrong_index) = '1' report "Second card not revealed" severity failure;
        check_face(wrong_index);
        wait for 110 ns;
        assert matched = x"0000" and opened = x"0000" and pairs = 0
            report "Wrong pair did not hide" severity failure;
        assert layout = first_layout report "Deck changed during game" severity failure;
        report "PASS: mismatch hides and renderer uses shuffled IDs" severity note;

        -- Solve every pair, including the eighth, and verify the entire mask.
        for id in 0 to 7 loop
            a := 0; c := 0; found := 0;
            for i in 0 to 15 loop
                if layout(i) = id then
                    if found = 0 then
                        a := i;
                    elsif found = 1 then
                        c := i;
                    end if;
                    found := found + 1;
                end if;
            end loop;
            assert found = 2 and a /= c report "Invalid pair" severity failure;
            move_to(a);
            press(3);
            check_face(a);
            move_to(c);
            press(3);
            check_face(c);
            wait for 110 ns;
            expected_mask(a) := '1';
            expected_mask(c) := '1';
            assert matched = expected_mask and opened = expected_mask
                report "Correct pair not retained" severity failure;
            assert to_integer(pairs) = id+1 report "Incorrect pair count" severity failure;
            if id < 7 then
                assert won = '0' report "Win asserted too early" severity failure;
            end if;
            assert layout = first_layout report "Deck changed mid-game" severity failure;
        end loop;
        assert won = '1' and matched = x"FFFF" and pairs = 8
            report "Game did not win after eight pairs" severity failure;
        press(3);
        assert won = '1' and pairs = 8 report "Won state was not locked" severity failure;
        report "PASS: all eight pairs matched, WIN asserted" severity note;

        -- Restart from WON, then restart again, with different reset durations.
        current_layout := first_layout;
        for game in 1 to 5 loop
            restart((40 + game * 20) * 1 ns);
            assert layout /= current_layout report "Consecutive boards repeated" severity failure;
            current_layout := layout;
            wait for (game + 1) * 37 ns;
        end loop;
        report "PASS: five consecutive restarts produce valid different boards" severity note;
        report "PASS: V2 SHUFFLE TEST COMPLETE" severity note;
        done <= true;
        wait;
    end process;
end architecture;
