library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package morse_vga_pkg is
    constant MAX_WORD_LEN : integer := 8;
    subtype ascii_t is std_logic_vector(7 downto 0);
    type word_array_t is array (0 to MAX_WORD_LEN-1) of ascii_t;
end package;
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.morse_vga_pkg.all;

entity word_buffer is
    port(
        clk            : in  std_logic;
        reset          : in  std_logic;
        char_in        : in  std_logic_vector(7 downto 0);
        char_valid     : in  std_logic;
        display_word   : out word_array_t;
        display_length : out unsigned(3 downto 0);
        word_ready     : out std_logic
    );
end entity;

architecture rtl of word_buffer is
    signal build_word   : word_array_t := (others => x"20");
    signal frozen_word  : word_array_t := (others => x"20");
    signal build_len    : unsigned(3 downto 0) := (others => '0');
    signal frozen_len   : unsigned(3 downto 0) := (others => '0');
    signal ready_reg    : std_logic := '0';

    function is_word_char(c : std_logic_vector(7 downto 0)) return boolean is
    begin
        return ((c >= x"41" and c <= x"5A") or  -- A-Z
                (c >= x"61" and c <= x"7A") or  -- a-z
                (c >= x"30" and c <= x"39"));   -- 0-9
    end function;

    function to_upper(c : std_logic_vector(7 downto 0)) return std_logic_vector is
        variable u : std_logic_vector(7 downto 0);
    begin
        u := c;
        if c >= x"61" and c <= x"7A" then
            u := std_logic_vector(unsigned(c) - 32);
        end if;
        return u;
    end function;

begin
    display_word   <= frozen_word;
    display_length <= frozen_len;
    word_ready     <= ready_reg;

    process(clk)
    begin
        if rising_edge(clk) then
            ready_reg <= '0';

            if reset = '1' then
                build_word  <= (others => x"20");
                frozen_word <= (others => x"20");
                build_len   <= (others => '0');
                frozen_len  <= (others => '0');
                ready_reg   <= '0';
            elsif char_valid = '1' then
                -- Space or Enter freezes the current word for the VGA display.
                if char_in = x"20" or char_in = x"0D" or char_in = x"0A" then
                    frozen_word <= build_word;
                    frozen_len  <= build_len;
                    build_word  <= (others => x"20");
                    build_len   <= (others => '0');
                    ready_reg   <= '1';
                elsif is_word_char(char_in) then
                    if build_len < MAX_WORD_LEN then
                        build_word(to_integer(build_len)) <= to_upper(char_in);
                        build_len <= build_len + 1;
                    end if;
                    -- If the word is longer than MAX_WORD_LEN, extra chars are ignored.
                end if;
            end if;
        end if;
    end process;
end architecture;
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity vga_timing is
    port(
        clk100    : in  std_logic;
        reset     : in  std_logic;
        hsync     : out std_logic;
        vsync     : out std_logic;
        video_on  : out std_logic;
        pixel_x   : out unsigned(9 downto 0);
        pixel_y   : out unsigned(9 downto 0);
        pixel_tick : out std_logic
    );
end entity;

architecture rtl of vga_timing is
    -- 640x480 @ ~60 Hz VGA timing, using 25 MHz pixel enable from 100 MHz clock.
    constant H_DISPLAY : integer := 640;
    constant H_FRONT   : integer := 16;
    constant H_SYNC    : integer := 96;
    constant H_BACK    : integer := 48;
    constant H_TOTAL   : integer := 800;

    constant V_DISPLAY : integer := 480;
    constant V_FRONT   : integer := 10;
    constant V_SYNC    : integer := 2;
    constant V_BACK    : integer := 33;
    constant V_TOTAL   : integer := 525;

    signal div_count : unsigned(1 downto 0) := (others => '0');
    signal tick      : std_logic := '0';
    signal h_count   : unsigned(9 downto 0) := (others => '0');
    signal v_count   : unsigned(9 downto 0) := (others => '0');
begin
    pixel_tick <= tick;
    pixel_x    <= h_count;
    pixel_y    <= v_count;

    video_on <= '1' when (to_integer(h_count) < H_DISPLAY and to_integer(v_count) < V_DISPLAY) else '0';

    -- VGA sync pulses are active low.
    hsync <= '0' when (to_integer(h_count) >= H_DISPLAY + H_FRONT and
                       to_integer(h_count) <  H_DISPLAY + H_FRONT + H_SYNC) else '1';

    vsync <= '0' when (to_integer(v_count) >= V_DISPLAY + V_FRONT and
                       to_integer(v_count) <  V_DISPLAY + V_FRONT + V_SYNC) else '1';

    process(clk100)
    begin
        if rising_edge(clk100) then
            if reset = '1' then
                div_count <= (others => '0');
                tick      <= '0';
                h_count   <= (others => '0');
                v_count   <= (others => '0');
            else
                div_count <= div_count + 1;
                tick <= '0';

                if div_count = "11" then
                    tick <= '1';

                    if h_count = H_TOTAL - 1 then
                        h_count <= (others => '0');
                        if v_count = V_TOTAL - 1 then
                            v_count <= (others => '0');
                        else
                            v_count <= v_count + 1;
                        end if;
                    else
                        h_count <= h_count + 1;
                    end if;
                end if;
            end if;
        end if;
    end process;
end architecture;
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.morse_vga_pkg.all;

entity vga_word_renderer is
    port(
        pixel_x        : in  unsigned(9 downto 0);
        pixel_y        : in  unsigned(9 downto 0);
        video_on       : in  std_logic;
        display_word   : in  word_array_t;
        display_length : in  unsigned(3 downto 0);
        red            : out std_logic_vector(3 downto 0);
        green          : out std_logic_vector(3 downto 0);
        blue           : out std_logic_vector(3 downto 0)
    );
end entity;

architecture rtl of vga_word_renderer is
    constant START_X       : integer := 72;
    constant LETTER_Y      : integer := 55;
    constant MORSE_Y       : integer := 145;
    constant COL_W         : integer := 64;
    constant FONT_SCALE    : integer := 5;
    constant FONT_W        : integer := 5;
    constant FONT_H        : integer := 7;
    constant SYMBOL_H      : integer := 18;
    constant SYMBOL_GAP_Y  : integer := 24;

    function font_row(c : std_logic_vector(7 downto 0); row : integer) return std_logic_vector is
        variable bits : std_logic_vector(4 downto 0) := "00000";
    begin
        case c is
            when x"41" => case row is when 0=>bits:="01110"; when 1=>bits:="10001"; when 2=>bits:="10001"; when 3=>bits:="11111"; when 4=>bits:="10001"; when 5=>bits:="10001"; when 6=>bits:="10001"; when others=>bits:="00000"; end case; -- A
            when x"42" => case row is when 0=>bits:="11110"; when 1=>bits:="10001"; when 2=>bits:="10001"; when 3=>bits:="11110"; when 4=>bits:="10001"; when 5=>bits:="10001"; when 6=>bits:="11110"; when others=>bits:="00000"; end case; -- B
            when x"43" => case row is when 0=>bits:="01111"; when 1=>bits:="10000"; when 2=>bits:="10000"; when 3=>bits:="10000"; when 4=>bits:="10000"; when 5=>bits:="10000"; when 6=>bits:="01111"; when others=>bits:="00000"; end case; -- C
            when x"44" => case row is when 0=>bits:="11110"; when 1=>bits:="10001"; when 2=>bits:="10001"; when 3=>bits:="10001"; when 4=>bits:="10001"; when 5=>bits:="10001"; when 6=>bits:="11110"; when others=>bits:="00000"; end case; -- D
            when x"45" => case row is when 0=>bits:="11111"; when 1=>bits:="10000"; when 2=>bits:="10000"; when 3=>bits:="11110"; when 4=>bits:="10000"; when 5=>bits:="10000"; when 6=>bits:="11111"; when others=>bits:="00000"; end case; -- E
            when x"46" => case row is when 0=>bits:="11111"; when 1=>bits:="10000"; when 2=>bits:="10000"; when 3=>bits:="11110"; when 4=>bits:="10000"; when 5=>bits:="10000"; when 6=>bits:="10000"; when others=>bits:="00000"; end case; -- F
            when x"47" => case row is when 0=>bits:="01111"; when 1=>bits:="10000"; when 2=>bits:="10000"; when 3=>bits:="10011"; when 4=>bits:="10001"; when 5=>bits:="10001"; when 6=>bits:="01111"; when others=>bits:="00000"; end case; -- G
            when x"48" => case row is when 0=>bits:="10001"; when 1=>bits:="10001"; when 2=>bits:="10001"; when 3=>bits:="11111"; when 4=>bits:="10001"; when 5=>bits:="10001"; when 6=>bits:="10001"; when others=>bits:="00000"; end case; -- H
            when x"49" => case row is when 0=>bits:="11111"; when 1=>bits:="00100"; when 2=>bits:="00100"; when 3=>bits:="00100"; when 4=>bits:="00100"; when 5=>bits:="00100"; when 6=>bits:="11111"; when others=>bits:="00000"; end case; -- I
            when x"4A" => case row is when 0=>bits:="00111"; when 1=>bits:="00010"; when 2=>bits:="00010"; when 3=>bits:="00010"; when 4=>bits:="10010"; when 5=>bits:="10010"; when 6=>bits:="01100"; when others=>bits:="00000"; end case; -- J
            when x"4B" => case row is when 0=>bits:="10001"; when 1=>bits:="10010"; when 2=>bits:="10100"; when 3=>bits:="11000"; when 4=>bits:="10100"; when 5=>bits:="10010"; when 6=>bits:="10001"; when others=>bits:="00000"; end case; -- K
            when x"4C" => case row is when 0=>bits:="10000"; when 1=>bits:="10000"; when 2=>bits:="10000"; when 3=>bits:="10000"; when 4=>bits:="10000"; when 5=>bits:="10000"; when 6=>bits:="11111"; when others=>bits:="00000"; end case; -- L
            when x"4D" => case row is when 0=>bits:="10001"; when 1=>bits:="11011"; when 2=>bits:="10101"; when 3=>bits:="10101"; when 4=>bits:="10001"; when 5=>bits:="10001"; when 6=>bits:="10001"; when others=>bits:="00000"; end case; -- M
            when x"4E" => case row is when 0=>bits:="10001"; when 1=>bits:="11001"; when 2=>bits:="10101"; when 3=>bits:="10011"; when 4=>bits:="10001"; when 5=>bits:="10001"; when 6=>bits:="10001"; when others=>bits:="00000"; end case; -- N
            when x"4F" => case row is when 0=>bits:="01110"; when 1=>bits:="10001"; when 2=>bits:="10001"; when 3=>bits:="10001"; when 4=>bits:="10001"; when 5=>bits:="10001"; when 6=>bits:="01110"; when others=>bits:="00000"; end case; -- O
            when x"50" => case row is when 0=>bits:="11110"; when 1=>bits:="10001"; when 2=>bits:="10001"; when 3=>bits:="11110"; when 4=>bits:="10000"; when 5=>bits:="10000"; when 6=>bits:="10000"; when others=>bits:="00000"; end case; -- P
            when x"51" => case row is when 0=>bits:="01110"; when 1=>bits:="10001"; when 2=>bits:="10001"; when 3=>bits:="10001"; when 4=>bits:="10101"; when 5=>bits:="10010"; when 6=>bits:="01101"; when others=>bits:="00000"; end case; -- Q
            when x"52" => case row is when 0=>bits:="11110"; when 1=>bits:="10001"; when 2=>bits:="10001"; when 3=>bits:="11110"; when 4=>bits:="10100"; when 5=>bits:="10010"; when 6=>bits:="10001"; when others=>bits:="00000"; end case; -- R
            when x"53" => case row is when 0=>bits:="01111"; when 1=>bits:="10000"; when 2=>bits:="10000"; when 3=>bits:="01110"; when 4=>bits:="00001"; when 5=>bits:="00001"; when 6=>bits:="11110"; when others=>bits:="00000"; end case; -- S
            when x"54" => case row is when 0=>bits:="11111"; when 1=>bits:="00100"; when 2=>bits:="00100"; when 3=>bits:="00100"; when 4=>bits:="00100"; when 5=>bits:="00100"; when 6=>bits:="00100"; when others=>bits:="00000"; end case; -- T
            when x"55" => case row is when 0=>bits:="10001"; when 1=>bits:="10001"; when 2=>bits:="10001"; when 3=>bits:="10001"; when 4=>bits:="10001"; when 5=>bits:="10001"; when 6=>bits:="01110"; when others=>bits:="00000"; end case; -- U
            when x"56" => case row is when 0=>bits:="10001"; when 1=>bits:="10001"; when 2=>bits:="10001"; when 3=>bits:="10001"; when 4=>bits:="10001"; when 5=>bits:="01010"; when 6=>bits:="00100"; when others=>bits:="00000"; end case; -- V
            when x"57" => case row is when 0=>bits:="10001"; when 1=>bits:="10001"; when 2=>bits:="10001"; when 3=>bits:="10101"; when 4=>bits:="10101"; when 5=>bits:="10101"; when 6=>bits:="01010"; when others=>bits:="00000"; end case; -- W
            when x"58" => case row is when 0=>bits:="10001"; when 1=>bits:="10001"; when 2=>bits:="01010"; when 3=>bits:="00100"; when 4=>bits:="01010"; when 5=>bits:="10001"; when 6=>bits:="10001"; when others=>bits:="00000"; end case; -- X
            when x"59" => case row is when 0=>bits:="10001"; when 1=>bits:="10001"; when 2=>bits:="01010"; when 3=>bits:="00100"; when 4=>bits:="00100"; when 5=>bits:="00100"; when 6=>bits:="00100"; when others=>bits:="00000"; end case; -- Y
            when x"5A" => case row is when 0=>bits:="11111"; when 1=>bits:="00001"; when 2=>bits:="00010"; when 3=>bits:="00100"; when 4=>bits:="01000"; when 5=>bits:="10000"; when 6=>bits:="11111"; when others=>bits:="00000"; end case; -- Z
            when x"30" => case row is when 0=>bits:="01110"; when 1=>bits:="10001"; when 2=>bits:="10011"; when 3=>bits:="10101"; when 4=>bits:="11001"; when 5=>bits:="10001"; when 6=>bits:="01110"; when others=>bits:="00000"; end case; -- 0
            when x"31" => case row is when 0=>bits:="00100"; when 1=>bits:="01100"; when 2=>bits:="00100"; when 3=>bits:="00100"; when 4=>bits:="00100"; when 5=>bits:="00100"; when 6=>bits:="01110"; when others=>bits:="00000"; end case; -- 1
            when x"32" => case row is when 0=>bits:="01110"; when 1=>bits:="10001"; when 2=>bits:="00001"; when 3=>bits:="00010"; when 4=>bits:="00100"; when 5=>bits:="01000"; when 6=>bits:="11111"; when others=>bits:="00000"; end case; -- 2
            when x"33" => case row is when 0=>bits:="11110"; when 1=>bits:="00001"; when 2=>bits:="00001"; when 3=>bits:="01110"; when 4=>bits:="00001"; when 5=>bits:="00001"; when 6=>bits:="11110"; when others=>bits:="00000"; end case; -- 3
            when x"34" => case row is when 0=>bits:="10010"; when 1=>bits:="10010"; when 2=>bits:="10010"; when 3=>bits:="11111"; when 4=>bits:="00010"; when 5=>bits:="00010"; when 6=>bits:="00010"; when others=>bits:="00000"; end case; -- 4
            when x"35" => case row is when 0=>bits:="11111"; when 1=>bits:="10000"; when 2=>bits:="10000"; when 3=>bits:="11110"; when 4=>bits:="00001"; when 5=>bits:="00001"; when 6=>bits:="11110"; when others=>bits:="00000"; end case; -- 5
            when x"36" => case row is when 0=>bits:="01111"; when 1=>bits:="10000"; when 2=>bits:="10000"; when 3=>bits:="11110"; when 4=>bits:="10001"; when 5=>bits:="10001"; when 6=>bits:="01110"; when others=>bits:="00000"; end case; -- 6
            when x"37" => case row is when 0=>bits:="11111"; when 1=>bits:="00001"; when 2=>bits:="00010"; when 3=>bits:="00100"; when 4=>bits:="01000"; when 5=>bits:="01000"; when 6=>bits:="01000"; when others=>bits:="00000"; end case; -- 7
            when x"38" => case row is when 0=>bits:="01110"; when 1=>bits:="10001"; when 2=>bits:="10001"; when 3=>bits:="01110"; when 4=>bits:="10001"; when 5=>bits:="10001"; when 6=>bits:="01110"; when others=>bits:="00000"; end case; -- 8
            when x"39" => case row is when 0=>bits:="01110"; when 1=>bits:="10001"; when 2=>bits:="10001"; when 3=>bits:="01111"; when 4=>bits:="00001"; when 5=>bits:="00001"; when 6=>bits:="11110"; when others=>bits:="00000"; end case; -- 9
            when others => bits := "00000";
        end case;
        return bits;
    end function;

    function morse_len(c : std_logic_vector(7 downto 0)) return integer is
    begin
        case c is
            when x"45" | x"54" => return 1; -- E,T
            when x"41" | x"49" | x"4D" | x"4E" => return 2;
            when x"44" | x"47" | x"4B" | x"4F" | x"52" | x"53" | x"55" | x"57" => return 3;
            when x"42" | x"43" | x"46" | x"48" | x"4A" | x"4C" | x"50" | x"51" | x"56" | x"58" | x"59" | x"5A" => return 4;
            when x"30" | x"31" | x"32" | x"33" | x"34" | x"35" | x"36" | x"37" | x"38" | x"39" => return 5;
            when others => return 0;
        end case;
    end function;

    -- Returns symbol 0..4. '0' means dot, '1' means dash.
    function morse_symbol(c : std_logic_vector(7 downto 0); idx : integer) return std_logic is
        variable pattern : std_logic_vector(4 downto 0) := "00000";
    begin
        case c is
            when x"41" => pattern := "01000"; -- A .-
            when x"42" => pattern := "10000"; -- B -...
            when x"43" => pattern := "10100"; -- C -.-.
            when x"44" => pattern := "10000"; -- D -..
            when x"45" => pattern := "00000"; -- E .
            when x"46" => pattern := "00100"; -- F ..-.
            when x"47" => pattern := "11000"; -- G --.
            when x"48" => pattern := "00000"; -- H ....
            when x"49" => pattern := "00000"; -- I ..
            when x"4A" => pattern := "01110"; -- J .---
            when x"4B" => pattern := "10100"; -- K -.-
            when x"4C" => pattern := "01000"; -- L .-..
            when x"4D" => pattern := "11000"; -- M --
            when x"4E" => pattern := "10000"; -- N -.
            when x"4F" => pattern := "11100"; -- O ---
            when x"50" => pattern := "01100"; -- P .--.
            when x"51" => pattern := "11010"; -- Q --.-
            when x"52" => pattern := "01000"; -- R .-.
            when x"53" => pattern := "00000"; -- S ...
            when x"54" => pattern := "10000"; -- T -
            when x"55" => pattern := "00100"; -- U ..-
            when x"56" => pattern := "00010"; -- V ...-
            when x"57" => pattern := "01100"; -- W .--
            when x"58" => pattern := "10010"; -- X -..-
            when x"59" => pattern := "10110"; -- Y -.--
            when x"5A" => pattern := "11000"; -- Z --..
            when x"30" => pattern := "11111"; -- 0 -----
            when x"31" => pattern := "01111"; -- 1 .----
            when x"32" => pattern := "00111"; -- 2 ..---
            when x"33" => pattern := "00011"; -- 3 ...--
            when x"34" => pattern := "00001"; -- 4 ....-
            when x"35" => pattern := "00000"; -- 5 .....
            when x"36" => pattern := "10000"; -- 6 -....
            when x"37" => pattern := "11000"; -- 7 --...
            when x"38" => pattern := "11100"; -- 8 ---..
            when x"39" => pattern := "11110"; -- 9 ----.
            when others => pattern := "00000";
        end case;
        return pattern(4 - idx);
    end function;

    function in_box(px, py, x0, y0, w, h : integer) return boolean is
    begin
        return (px >= x0 and px < x0 + w and py >= y0 and py < y0 + h);
    end function;

begin
    process(pixel_x, pixel_y, video_on, display_word, display_length)
        variable px, py       : integer;
        variable draw_letter  : boolean;
        variable draw_morse   : boolean;
        variable col_x        : integer;
        variable local_x      : integer;
        variable local_y      : integer;
        variable font_col     : integer;
        variable font_r       : integer;
        variable row_bits     : std_logic_vector(4 downto 0);
        variable sym_y        : integer;
        variable c            : std_logic_vector(7 downto 0);
        variable len          : integer;
    begin
        px := to_integer(pixel_x);
        py := to_integer(pixel_y);
        draw_letter := false;
        draw_morse  := false;

        if video_on = '1' then
            -- Simple border lines.
            if py = 25 or py = 430 or px = 35 or px = 605 then
                draw_letter := true;
            end if;

            for i in 0 to MAX_WORD_LEN-1 loop
                if i < to_integer(display_length) then
                    c := display_word(i);
                    col_x := START_X + i * COL_W;

                    -- Draw 5x7 block font letter.
                    if px >= col_x and px < col_x + FONT_W * FONT_SCALE and
                       py >= LETTER_Y and py < LETTER_Y + FONT_H * FONT_SCALE then
                        local_x := px - col_x;
                        local_y := py - LETTER_Y;
                        font_col := local_x / FONT_SCALE;
                        font_r   := local_y / FONT_SCALE;
                        row_bits := font_row(c, font_r);
                        if row_bits(4 - font_col) = '1' then
                            draw_letter := true;
                        end if;
                    end if;

                    -- Draw vertical Morse column below the letter.
                    len := morse_len(c);
                    for j in 0 to 4 loop
                        if j < len then
                            sym_y := MORSE_Y + j * SYMBOL_GAP_Y;
                            if morse_symbol(c, j) = '0' then
                                -- dot: square block centered in column
                                if in_box(px, py, col_x + 7, sym_y, 12, 12) then
                                    draw_morse := true;
                                end if;
                            else
                                -- dash: horizontal rectangle
                                if in_box(px, py, col_x, sym_y + 3, 28, 8) then
                                    draw_morse := true;
                                end if;
                            end if;
                        end if;
                    end loop;
                end if;
            end loop;
        end if;

        if video_on = '0' then
            red   <= "0000";
            green <= "0000";
            blue  <= "0000";
        elsif draw_letter then
            red   <= "1111";
            green <= "1111";
            blue  <= "1111";
        elsif draw_morse then
            red   <= "0000";
            green <= "1111";
            blue  <= "1111";
        else
            red   <= "0000";
            green <= "0000";
            blue  <= "0011";
        end if;
    end process;
end architecture;
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.morse_vga_pkg.all;

entity vga_status_display is
    port(
        clk100     : in  std_logic;
        reset      : in  std_logic;
        uart_data  : in  std_logic_vector(7 downto 0);
        uart_valid : in  std_logic;
        hsync      : out std_logic;
        vsync      : out std_logic;
        red        : out std_logic_vector(3 downto 0);
        green      : out std_logic_vector(3 downto 0);
        blue       : out std_logic_vector(3 downto 0)
    );
end entity;

architecture structural of vga_status_display is
    signal display_word   : word_array_t;
    signal display_length : unsigned(3 downto 0);
    signal word_ready     : std_logic;
    signal pixel_x        : unsigned(9 downto 0);
    signal pixel_y        : unsigned(9 downto 0);
    signal video_on       : std_logic;
    signal pixel_tick     : std_logic;
begin
    U_BUF : entity work.word_buffer
        port map(
            clk            => clk100,
            reset          => reset,
            char_in        => uart_data,
            char_valid     => uart_valid,
            display_word   => display_word,
            display_length => display_length,
            word_ready     => word_ready
        );

    U_TIMING : entity work.vga_timing
        port map(
            clk100     => clk100,
            reset      => reset,
            hsync      => hsync,
            vsync      => vsync,
            video_on   => video_on,
            pixel_x    => pixel_x,
            pixel_y    => pixel_y,
            pixel_tick => pixel_tick
        );

    U_RENDER : entity work.vga_word_renderer
        port map(
            pixel_x        => pixel_x,
            pixel_y        => pixel_y,
            video_on       => video_on,
            display_word   => display_word,
            display_length => display_length,
            red            => red,
            green          => green,
            blue           => blue
        );
end architecture;








