-- VGA 640x480, nominal ~60 Hz with 25 MHz pixel clock enable.
-- Only one actual clock domain: 100 MHz. Pixel timing updates every fourth cycle.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity vga_controller is
    port (
        clk100   : in  std_logic;
        rst      : in  std_logic;
        pixel_x  : out integer range 0 to 799;
        pixel_y  : out integer range 0 to 524;
        video_on : out std_logic;
        hsync    : out std_logic;
        vsync    : out std_logic
    );
end entity;

architecture rtl of vga_controller is
    constant H_VISIBLE : integer := 640;
    constant H_FRONT   : integer := 16;
    constant H_SYNC    : integer := 96;
    constant H_TOTAL   : integer := 800;
    constant V_VISIBLE : integer := 480;
    constant V_FRONT   : integer := 10;
    constant V_SYNC    : integer := 2;
    constant V_TOTAL   : integer := 525;

    signal div4 : unsigned(1 downto 0) := (others => '0');
    signal hc : integer range 0 to H_TOTAL-1 := 0;
    signal vc : integer range 0 to V_TOTAL-1 := 0;
begin
    process (clk100)
    begin
        if rising_edge(clk100) then
            if rst = '1' then
                div4 <= (others => '0');
                hc <= 0;
                vc <= 0;
            else
                div4 <= div4 + 1;
                if div4 = "11" then
                    if hc = H_TOTAL - 1 then
                        hc <= 0;
                        if vc = V_TOTAL - 1 then
                            vc <= 0;
                        else
                            vc <= vc + 1;
                        end if;
                    else
                        hc <= hc + 1;
                    end if;
                end if;
            end if;
        end if;
    end process;

    pixel_x <= hc;
    pixel_y <= vc;
    video_on <= '1' when (hc < H_VISIBLE and vc < V_VISIBLE) else '0';
    hsync <= '0' when (hc >= H_VISIBLE + H_FRONT and
                       hc < H_VISIBLE + H_FRONT + H_SYNC) else '1';
    vsync <= '0' when (vc >= V_VISIBLE + V_FRONT and
                       vc < V_VISIBLE + V_FRONT + V_SYNC) else '1';
end architecture;
