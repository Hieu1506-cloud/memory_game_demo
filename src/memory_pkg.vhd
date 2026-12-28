-- STT 37 - Memory (lat the) - Arty A7-35T
-- Starting deck: eight pairs; the game engine shuffles a writable copy.
library ieee;
use ieee.std_logic_1164.all;

package memory_pkg is
    subtype card_id_t is integer range 0 to 7;
    type card_map_t is array (0 to 15) of card_id_t;
    constant INITIAL_CARD_MAP : card_map_t := (
         0, 1, 2, 3,
         4, 5, 6, 7,
         3, 2, 1, 0,
         7, 6, 5, 4
    );
end package memory_pkg;
