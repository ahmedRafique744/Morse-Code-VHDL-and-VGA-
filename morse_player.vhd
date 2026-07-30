library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity morse_player is
    generic (
        T_TICKS : integer := 20
    );
    port (
        clk        : in  std_logic;
        start      : in  std_logic;
        morse_code : in  std_logic_vector(11 downto 0);
        busy       : out std_logic;
        done       : out std_logic;
        morse_out  : out std_logic
    );
end morse_player;

architecture Behavioral of morse_player is
    type state_type is (idle, load_symbol, symbol_on, symbol_gap, finished);
    signal state : state_type := idle;

    signal pattern    : std_logic_vector(11 downto 0) := (others => '0');
    signal tick_count : integer range 0 to T_TICKS * 7 := 0;
    signal target     : integer range 0 to T_TICKS * 7 := 0;
begin

    process(clk)
    begin
        if rising_edge(clk) then
            done <= '0';

            case state is

                when idle =>
                    busy <= '0';
                    morse_out <= '0';
                    tick_count <= 0;

                    if start = '1' then
                        pattern <= morse_code;
                        busy <= '1';
                        state <= load_symbol;
                    end if;

                when load_symbol =>
                    tick_count <= 0;

                    if pattern(11 downto 10) = "00" then
                        state <= finished;

                    elsif pattern(11 downto 10) = "01" then
                        target <= T_TICKS;
                        morse_out <= '1';
                        state <= symbol_on;

                    elsif pattern(11 downto 10) = "10" then
                        target <= 3 * T_TICKS;
                        morse_out <= '1';
                        state <= symbol_on;

                    else
                        target <= 7 * T_TICKS;
                        morse_out <= '0';
                        state <= symbol_gap;
                    end if;

                when symbol_on =>
                    if tick_count = target - 1 then
                        tick_count <= 0;
                        morse_out <= '0';
                        target <= T_TICKS;
                        state <= symbol_gap;
                    else
                        tick_count <= tick_count + 1;
                    end if;

                when symbol_gap =>
                    if tick_count = target - 1 then
                        tick_count <= 0;
                        pattern <= pattern(9 downto 0) & "00";
                        state <= load_symbol;
                    else
                        tick_count <= tick_count + 1;
                    end if;

                when finished =>
                    busy <= '0';
                    morse_out <= '0';
                    done <= '1';
                    state <= idle;

            end case;
        end if;
    end process;

end Behavioral;
