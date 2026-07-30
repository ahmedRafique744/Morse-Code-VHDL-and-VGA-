library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity fifo_queue is
    generic (
        DEPTH : integer := 16
    );
    port (
        clk      : in  std_logic;
        write_en : in  std_logic;
        read_en  : in  std_logic;
        data_in  : in  std_logic_vector(7 downto 0);
        data_out : out std_logic_vector(7 downto 0);
        empty    : out std_logic;
        full     : out std_logic
    );
end fifo_queue;

architecture Behavioral of fifo_queue is
    type mem_type is array (0 to DEPTH - 1) of std_logic_vector(7 downto 0);
    signal mem : mem_type := (others => (others => '0'));

    signal w_addr : integer range 0 to DEPTH - 1 := 0;
    signal r_addr : integer range 0 to DEPTH - 1 := 0;
    signal count  : integer range 0 to DEPTH := 0;
begin

    data_out <= mem(r_addr);

    empty <= '1' when count = 0 else '0';
    full  <= '1' when count = DEPTH else '0';

    process(clk)
        variable did_write : boolean;
        variable did_read  : boolean;
    begin
        if rising_edge(clk) then
            did_write := false;
            did_read  := false;

            if write_en = '1' and count < DEPTH then
                mem(w_addr) <= data_in;
                did_write := true;

                if w_addr = DEPTH - 1 then
                    w_addr <= 0;
                else
                    w_addr <= w_addr + 1;
                end if;
            end if;

            if read_en = '1' and count > 0 then
                did_read := true;

                if r_addr = DEPTH - 1 then
                    r_addr <= 0;
                else
                    r_addr <= r_addr + 1;
                end if;
            end if;

            if did_write and not did_read then
                count <= count + 1;
            elsif did_read and not did_write then
                count <= count - 1;
            end if;
        end if;
    end process;

end Behavioral;