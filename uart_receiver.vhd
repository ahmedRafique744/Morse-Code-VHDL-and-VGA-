library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity uart_receiver is
    generic (
        CLKS_PER_BIT : integer := 39
    );
    port (
        clk         : in  std_logic;
        rx          : in  std_logic;
        data_out    : out std_logic_vector(7 downto 0);
        data_ready  : out std_logic;
        frame_error : out std_logic
    );
end uart_receiver;

architecture Behavioral of uart_receiver is
    type state_type is (idle, start_wait, data_bits, stop_bit);
    signal state : state_type := idle;

    signal clk_count : integer range 0 to CLKS_PER_BIT := 0;
    signal bit_index : integer range 0 to 7 := 0;
    signal rx_data   : std_logic_vector(7 downto 0) := (others => '0');
begin

    process(clk)
    begin
        if rising_edge(clk) then
            data_ready  <= '0';
            frame_error <= '0';

            case state is
                when idle =>
                    clk_count <= 0;
                    bit_index <= 0;

                    if rx = '0' then
                        state <= start_wait;
                    end if;

                when start_wait =>
                    if clk_count = CLKS_PER_BIT / 2 then
                        clk_count <= 0;

                        if rx = '0' then
                            state <= data_bits;
                        else
                            state <= idle;
                        end if;
                    else
                        clk_count <= clk_count + 1;
                    end if;

                when data_bits =>
                    if clk_count = CLKS_PER_BIT - 1 then
                        clk_count <= 0;
                        rx_data(bit_index) <= rx;

                        if bit_index = 7 then
                            bit_index <= 0;
                            state <= stop_bit;
                        else
                            bit_index <= bit_index + 1;
                        end if;
                    else
                        clk_count <= clk_count + 1;
                    end if;

                when stop_bit =>
                    if clk_count = CLKS_PER_BIT - 1 then
                        clk_count <= 0;

                        if rx = '1' then
                            data_out <= rx_data;
                            data_ready <= '1';
                        else
                            frame_error <= '1';
                        end if;

                        state <= idle;
                    else
                        clk_count <= clk_count + 1;
                    end if;
            end case;
        end if;
    end process;

end Behavioral;