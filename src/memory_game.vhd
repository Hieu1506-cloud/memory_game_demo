-- Game engine, 4x4 cards. BTN0 left, BTN1 right, BTN2 next row, BTN3 select.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.memory_pkg.all;

entity memory_game is
    generic (HOLD_CYCLES : positive := 100000000); -- 1 second @ 100 MHz
    port (
        clk100      : in  std_logic;
        rst         : in  std_logic;
        btn_pulse   : in  std_logic_vector(3 downto 0);
        cursor_pos  : out integer range 0 to 15;
        open_mask   : out std_logic_vector(15 downto 0);
        matched_mask: out std_logic_vector(15 downto 0);
        pairs_found : out unsigned(3 downto 0);
        win         : out std_logic;
        card_layout : out card_map_t;
        ready       : out std_logic
    );
end entity;

architecture rtl of memory_game is
    type state_t is (SHUFFLE, SHUFFLE_CHECK, WAIT_FIRST, WAIT_SECOND, SHOW_PAIR, WON);
    signal state : state_t := SHUFFLE;
    signal deck : card_map_t := INITIAL_CARD_MAP;
    -- Keep the last completed layout across warm resets, so the next one differs.
    signal previous_deck : card_map_t := INITIAL_CARD_MAP;
    signal shuffle_index : integer range 1 to 15 := 15;
    signal random_value : unsigned(15 downto 0);
    signal cursor : integer range 0 to 15 := 0;
    signal first_card  : integer range 0 to 15 := 0;
    signal second_card : integer range 0 to 15 := 0;
    signal matched : std_logic_vector(15 downto 0) := (others => '0');
    signal count_pairs : integer range 0 to 8 := 0;
    signal wait_count : integer range 0 to HOLD_CYCLES - 1 := 0;
begin
    random_inst : entity work.lfsr
        port map (clk100 => clk100, value => random_value);

    card_layout <= deck;
    ready <= '1' when rst = '0' and state /= SHUFFLE and state /= SHUFFLE_CHECK else '0';
    cursor_pos   <= cursor;
    matched_mask <= matched;
    pairs_found  <= to_unsigned(count_pairs, 4);
    win          <= '1' when state = WON else '0';

    -- Show permanently matched cards and the temporarily opened card(s).
    process (state, matched, first_card, second_card)
        variable visible : std_logic_vector(15 downto 0);
    begin
        visible := matched;
        if state = WAIT_SECOND or state = SHOW_PAIR then
            visible(first_card) := '1';
        end if;
        if state = SHOW_PAIR then
            visible(second_card) := '1';
        end if;
        open_mask <= visible;
    end process;

    process (clk100)
        variable j : integer range 0 to 15;
        variable candidate : card_map_t;
    begin
        if rising_edge(clk100) then
            if rst = '1' then
                state <= SHUFFLE;
                deck <= INITIAL_CARD_MAP;
                shuffle_index <= 15;
                cursor <= 0;
                first_card <= 0;
                second_card <= 0;
                matched <= (others => '0');
                count_pairs <= 0;
                wait_count <= 0;
            else
                -- Cursor movement allowed while waiting for a card choice.
                if state = WAIT_FIRST or state = WAIT_SECOND then
                    if btn_pulse(0) = '1' then -- LEFT within a row
                        if cursor mod 4 = 0 then
                            cursor <= cursor + 3;
                        else
                            cursor <= cursor - 1;
                        end if;
                    elsif btn_pulse(1) = '1' then -- RIGHT within a row
                        if cursor mod 4 = 3 then
                            cursor <= cursor - 3;
                        else
                            cursor <= cursor + 1;
                        end if;
                    elsif btn_pulse(2) = '1' then -- DOWN / wrap to top
                        if cursor >= 12 then
                            cursor <= cursor - 12;
                        else
                            cursor <= cursor + 4;
                        end if;
                    end if;
                end if;

                case state is
                    when SHUFFLE =>
                        -- Fisher-Yates: choose j in [0, shuffle_index].
                        -- Reject 4-bit candidates outside the range (no divider).
                        -- Each valid step swaps two cards; eight pairs are preserved.
                        j := to_integer(random_value(3 downto 0));
                        if j <= shuffle_index then
                            if j /= shuffle_index then
                                deck(shuffle_index) <= deck(j);
                                deck(j) <= deck(shuffle_index);
                            end if;
                            if shuffle_index = 1 then
                                state <= SHUFFLE_CHECK;
                            else
                                shuffle_index <= shuffle_index - 1;
                            end if;
                        end if;

                    when SHUFFLE_CHECK =>
                        -- The final swap has committed. Avoid repeating the last
                        -- completed board, even if the pseudorandom choices repeat.
                        candidate := deck;
                        if deck = previous_deck then
                            for k in 0 to 14 loop
                                candidate(k) := deck(k+1);
                            end loop;
                            candidate(15) := deck(0);
                        end if;
                        deck <= candidate;
                        previous_deck <= candidate;
                        state <= WAIT_FIRST;

                    when WAIT_FIRST =>
                        if btn_pulse(3) = '1' and matched(cursor) = '0' then
                            first_card <= cursor;
                            state <= WAIT_SECOND;
                        end if;

                    when WAIT_SECOND =>
                        if btn_pulse(3) = '1' and cursor /= first_card
                           and matched(cursor) = '0' then
                            second_card <= cursor;
                            wait_count <= 0;
                            state <= SHOW_PAIR;
                        end if;

                    when SHOW_PAIR =>
                        if wait_count = HOLD_CYCLES - 1 then
                            wait_count <= 0;
                            if deck(first_card) = deck(second_card) then
                                matched(first_card) <= '1';
                                matched(second_card) <= '1';
                                count_pairs <= count_pairs + 1;
                                if count_pairs = 7 then
                                    state <= WON;
                                else
                                    state <= WAIT_FIRST;
                                end if;
                            else
                                state <= WAIT_FIRST;
                            end if;
                        else
                            wait_count <= wait_count + 1;
                        end if;

                    when WON =>
                        null; -- Wait for SW0 reset
                end case;
            end if;
        end if;
    end process;
end architecture;
