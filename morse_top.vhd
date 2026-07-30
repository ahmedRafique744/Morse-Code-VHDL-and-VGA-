library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity morse_top is
    generic (
        CLKS_PER_BIT : integer := 1500;
        T_TICKS      : integer := 25000000
    );
    port (
        clk       : in  std_logic;
        rx        : in  std_logic;
        morse_out : out std_logic;
        led_out   : out std_logic
    );
end morse_top;

architecture Behavioral of morse_top is

    signal uart_data   : std_logic_vector(7 downto 0);
    signal uart_ready  : std_logic;
    signal frame_error : std_logic;
	signal morse_sig   : std_logic;
	signal uart_seen   : std_logic := '0';

    signal fifo_data_out : std_logic_vector(7 downto 0);
    signal fifo_empty    : std_logic;
    signal fifo_full     : std_logic;
    signal fifo_read     : std_logic := '0';

    signal morse_code : std_logic_vector(11 downto 0);

    signal player_start : std_logic := '0';
    signal player_busy  : std_logic;
    signal player_done  : std_logic;

    type ctrl_state_type is (wait_for_data, read_fifo, start_player, wait_player);
    signal ctrl_state : ctrl_state_type := wait_for_data;

begin

    uart_inst : entity work.uart_receiver
        generic map (CLKS_PER_BIT => CLKS_PER_BIT)
        port map (
            clk         => clk,
            rx          => rx,
            data_out    => uart_data,
            data_ready  => uart_ready,
            frame_error => frame_error
        );

    fifo_inst : entity work.fifo_queue
        generic map (DEPTH => 16)
        port map (
            clk      => clk,
            write_en => uart_ready,
            read_en  => fifo_read,
            data_in  => uart_data,
            data_out => fifo_data_out,
            empty    => fifo_empty,
            full     => fifo_full
        );

    rom_inst : entity work.morse_rom
        port map (
            ascii_in   => fifo_data_out,
            morse_code => morse_code
        );

    player_inst : entity work.morse_player
        generic map (T_TICKS => T_TICKS)
        port map (
            clk        => clk,
            start      => player_start,
            morse_code => morse_code,
            busy       => player_busy,
            done       => player_done,
            morse_out  => morse_sig
        );

    led_out <= morse_sig;
	morse_out <= morse_sig;

    process(clk)
    begin
        if rising_edge(clk) then        
            if uart_ready = '1' then            
                uart_seen <= '1';                   
            end if;         
        end if;                 
    end process;        

    
    process(clk)
begin
    if rising_edge(clk) then
        fifo_read <= '0';
        player_start <= '0';

        case ctrl_state is

            when wait_for_data =>
                if fifo_empty = '0' and player_busy = '0' then
                    fifo_read <= '1';
                    ctrl_state <= read_fifo;
                end if;

            when read_fifo =>
                ctrl_state <= start_player;

            when start_player =>
                player_start <= '1';
                ctrl_state <= wait_player;

            when wait_player =>
                if player_done = '1' then
                    ctrl_state <= wait_for_data;
                end if;

        end case;
    end if;
end process;


end Behavioral;