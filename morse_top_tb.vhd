
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity morse_top_tb is
end morse_top_tb;

architecture testbench of morse_top_tb is
    signal clk       : std_logic := '0';
    signal rx        : std_logic := '1';
    signal morse_out : std_logic;
    signal led_out   : std_logic;

    constant CLK_PERIOD : time := 10 ns;
    constant BIT_PERIOD : time := 390 ns;
begin

    uut : entity work.morse_top
        generic map (
            CLKS_PER_BIT => 39,
            T_TICKS      => 10
        )
        port map (
            clk       => clk,
            rx        => rx,
            morse_out => morse_out,
            led_out   => led_out
        );

    clk <= not clk after CLK_PERIOD / 2;

    process
        procedure send_byte(data : std_logic_vector(7 downto 0)) is
        begin
            rx <= '0';
            wait for BIT_PERIOD;

            for i in 0 to 7 loop
                rx <= data(i);
                wait for BIT_PERIOD;
            end loop;

            rx <= '1';
            wait for BIT_PERIOD;
        end procedure;
    begin
        wait for 200 ns;

        report "Sending S";
        send_byte(x"53");

        wait for 1000 ns;

        report "Sending O";
        send_byte(x"4F");

        wait for 1000 ns;

        report "Sending S";
        send_byte(x"53");

        wait for 100 us;

        report "Top-level Morse system test complete";
        wait;
    end process;

end testbench;