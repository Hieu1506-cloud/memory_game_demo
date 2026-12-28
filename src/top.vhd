-- Top-level module for Arty A7-35T + Pmod VGA (JB and JC).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.memory_pkg.all;

entity top is
    port (
        clk100mhz : in  std_logic;
        btn       : in  std_logic_vector(3 downto 0);
        sw        : in  std_logic_vector(0 downto 0);
        led       : out std_logic_vector(3 downto 0);
        vga_r     : out std_logic_vector(3 downto 0);
        vga_g     : out std_logic_vector(3 downto 0);
        vga_b     : out std_logic_vector(3 downto 0);
        vga_hs    : out std_logic;
        vga_vs    : out std_logic
    );
end entity;

architecture structural of top is
    signal reset_sync : std_logic_vector(1 downto 0) := (others => '0');
    signal rst : std_logic;
    signal pulse : std_logic_vector(3 downto 0);
    signal x : integer range 0 to 799;
    signal y : integer range 0 to 524;
    signal active_video : std_logic;
    signal cursor : integer range 0 to 15;
    signal opened, matched : std_logic_vector(15 downto 0);
    signal pairs : unsigned(3 downto 0);
    signal game_won : std_logic;
    signal card_layout : card_map_t;
begin
    -- Synchronize the reset switch, with synchronous resets in the submodules.
    process (clk100mhz)
    begin
        if rising_edge(clk100mhz) then
            reset_sync <= reset_sync(0) & sw(0);
        end if;
    end process;
    rst <= reset_sync(1);

    buttons_inst : entity work.button_debounce
        generic map (STABLE_CYCLES => 1000000)
        port map (clk100 => clk100mhz, rst => rst,
                  btn_raw => btn, btn_pulse => pulse);

    vga_inst : entity work.vga_controller
        port map (clk100 => clk100mhz, rst => rst,
                  pixel_x => x, pixel_y => y, video_on => active_video,
                  hsync => vga_hs, vsync => vga_vs);

    game_inst : entity work.memory_game
        generic map (HOLD_CYCLES => 100000000)
        port map (clk100 => clk100mhz, rst => rst, btn_pulse => pulse,
                  cursor_pos => cursor, open_mask => opened,
                  matched_mask => matched, pairs_found => pairs,
                  win => game_won, card_layout => card_layout, ready => open);

    draw_inst : entity work.game_renderer
        port map (pixel_x => x, pixel_y => y, video_on => active_video,
                  card_layout => card_layout,
                  cursor_pos => cursor, open_mask => opened,
                  matched_mask => matched, pairs_found => pairs, win => game_won,
                  vga_r => vga_r, vga_g => vga_g, vga_b => vga_b);

    led <= std_logic_vector(pairs);
end architecture;
