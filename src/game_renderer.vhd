-- Draw simple 4x4 cards directly from pixel coordinates (no framebuffer).
-- Each revealed card has a distinct color and a 7-segment ID (0..7).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.memory_pkg.all;

entity game_renderer is
    port (
        pixel_x     : in  integer range 0 to 799;
        pixel_y     : in  integer range 0 to 524;
        video_on    : in  std_logic;
        card_layout : in  card_map_t;
        cursor_pos  : in  integer range 0 to 15;
        open_mask   : in  std_logic_vector(15 downto 0);
        matched_mask: in  std_logic_vector(15 downto 0);
        pairs_found : in  unsigned(3 downto 0);
        win         : in  std_logic;
        vga_r       : out std_logic_vector(3 downto 0);
        vga_g       : out std_logic_vector(3 downto 0);
        vga_b       : out std_logic_vector(3 downto 0)
    );
end entity;

architecture rtl of game_renderer is
    constant X_START : integer := 118;
    constant Y_START : integer := 45;
    constant CARD_W  : integer := 92;
    constant CARD_H  : integer := 90;
    constant STEP_X  : integer := 104;
    constant STEP_Y  : integer := 102;
begin
    process (pixel_x, pixel_y, video_on, cursor_pos, open_mask,
             matched_mask, pairs_found, win, card_layout)
        variable rgb : std_logic_vector(11 downto 0);
        variable lx, ly, c, r, idx, ident : integer;
        variable dx, dy : integer;
        variable seg : std_logic_vector(6 downto 0);
        variable on_segment : boolean;
    begin
        rgb := x"000";
        if video_on = '1' then
            rgb := x"112"; -- navy background

            -- 8-segment progress strip across the top.
            if pixel_y >= 10 and pixel_y < 26 then
                for j in 0 to 7 loop
                    if pixel_x >= 118 + j * 51 and pixel_x < 164 + j * 51 then
                        if j < to_integer(pairs_found) then
                            rgb := x"3E7";
                        else
                            rgb := x"334";
                        end if;
                    end if;
                end loop;
            end if;

            -- Green strip means the game is complete.
            if win = '1' and pixel_y >= 30 and pixel_y < 38 then
                rgb := x"2F4";
            end if;

            if pixel_x >= X_START and pixel_x < X_START + 4 * STEP_X and
               pixel_y >= Y_START and pixel_y < Y_START + 4 * STEP_Y then
                c := (pixel_x - X_START) / STEP_X;
                r := (pixel_y - Y_START) / STEP_Y;
                lx := (pixel_x - X_START) mod STEP_X;
                ly := (pixel_y - Y_START) mod STEP_Y;
                idx := r * 4 + c;

                if lx < CARD_W and ly < CARD_H then
                    -- Colored border: selected yellow, solved green, default light blue.
                    if lx < 4 or lx >= CARD_W - 4 or
                       ly < 4 or ly >= CARD_H - 4 then
                        if idx = cursor_pos then
                            rgb := x"FF0";
                        elsif matched_mask(idx) = '1' then
                            rgb := x"1F6";
                        else
                            rgb := x"89B";
                        end if;
                    elsif open_mask(idx) = '0' then
                        rgb := x"236"; -- face-down card
                        if lx >= 37 and lx < 55 and ly >= 35 and ly < 55 then
                            rgb := x"79C"; -- simple symbol on the back
                        end if;
                    else
                        ident := card_layout(idx);
                        case ident is
                            when 0 => rgb := x"E43";
                            when 1 => rgb := x"3BE";
                            when 2 => rgb := x"FD3";
                            when 3 => rgb := x"A5F";
                            when 4 => rgb := x"3D6";
                            when 5 => rgb := x"F7A";
                            when 6 => rgb := x"E92";
                            when others => rgb := x"5DD";
                        end case;

                        -- 7-segment digit drawn in the center of each open card.
                        case ident is
                            when 0 => seg := "1111110";
                            when 1 => seg := "0110000";
                            when 2 => seg := "1101101";
                            when 3 => seg := "1111001";
                            when 4 => seg := "0110011";
                            when 5 => seg := "1011011";
                            when 6 => seg := "1011111";
                            when others => seg := "1110000";
                        end case;
                        dx := lx - 36;
                        dy := ly - 24;
                        on_segment := false;
                        if dx >= 0 and dx < 21 and dy >= 0 and dy < 41 then
                            -- seg(6..0) = a,b,c,d,e,f,g
                            if seg(6) = '1' and dy < 4 and dx >= 4 and dx <= 16 then
                                on_segment := true;
                            end if;
                            if seg(5) = '1' and dx >= 17 and dy >= 4 and dy < 19 then
                                on_segment := true;
                            end if;
                            if seg(4) = '1' and dx >= 17 and dy >= 22 and dy < 37 then
                                on_segment := true;
                            end if;
                            if seg(3) = '1' and dy >= 37 and dx >= 4 and dx <= 16 then
                                on_segment := true;
                            end if;
                            if seg(2) = '1' and dx < 4 and dy >= 22 and dy < 37 then
                                on_segment := true;
                            end if;
                            if seg(1) = '1' and dx < 4 and dy >= 4 and dy < 19 then
                                on_segment := true;
                            end if;
                            if seg(0) = '1' and dy >= 19 and dy < 23 and
                               dx >= 4 and dx <= 16 then
                                on_segment := true;
                            end if;
                        end if;
                        if on_segment then
                            rgb := x"FFF";
                        end if;
                    end if;
                end if;
            end if;
        end if;
        vga_r <= rgb(11 downto 8);
        vga_g <= rgb(7 downto 4);
        vga_b <= rgb(3 downto 0);
    end process;
end architecture;
