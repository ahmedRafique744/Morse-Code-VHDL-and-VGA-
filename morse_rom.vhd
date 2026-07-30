library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity morse_rom is
    port (
        ascii_in   : in  std_logic_vector(7 downto 0);
        morse_code : out std_logic_vector(11 downto 0)
    );
end morse_rom;

architecture Behavioral of morse_rom is
begin
    process(ascii_in)
    begin
        case ascii_in is
            when x"53" | x"73" => morse_code <= "010101000000"; -- S ...
            when x"4F" | x"6F" => morse_code <= "101010000000"; -- O ---
            when x"41" | x"61" => morse_code <= "011000000000"; -- A .-
            when x"42" | x"62" => morse_code <= "100101010000"; -- B -...
            when x"43" | x"63" => morse_code <= "100110010000"; -- C -.-.
            when x"44" | x"64" => morse_code <= "100101000000"; -- D -..
            when x"45" | x"65" => morse_code <= "010000000000"; -- E .
            when x"54" | x"74" => morse_code <= "100000000000"; -- T -
            when x"20"         => morse_code <= "111111000000"; -- space
            when x"46" | x"66" => morse_code <= "010110010000"; -- F --
            when x"47" | x"67" => morse_code <= "101001000000"; -- G --
            when x"48" | x"68" => morse_code <= "010101010000"; -- H --
            when x"49" | x"69" => morse_code <= "010100000000"; -- I --
            when x"4A" | x"6A" => morse_code <= "011010100000"; -- J --
            when x"4B" | x"6B" => morse_code <= "100110000000"; -- K --
            when x"4C" | x"6C" => morse_code <= "011001010000"; -- L --
            when x"4D" | x"6D" => morse_code <= "101000000000"; -- M --
            when x"4E" | x"6E" => morse_code <= "100100000000"; -- N --
            when x"50" | x"70" => morse_code <= "011010010000"; -- P --
            when x"51" | x"71" => morse_code <= "101001100000"; -- Q --
            when x"52" | x"72" => morse_code <= "011001000000"; -- R --
            when x"55" | x"75" => morse_code <= "010110000000"; -- U --
            when x"56" | x"76" => morse_code <= "010101100000"; -- V --
            when x"57" | x"77" => morse_code <= "011010000000"; -- W --
            when x"58" | x"78" => morse_code <= "100101100000"; -- X --
            when x"59" | x"79" => morse_code <= "100110100000"; -- Y --
            when x"5A" | x"7A" => morse_code <= "101001010000"; -- Z --
            when x"30"         => morse_code <= "101010101000"; -- 0 --
            when x"31"         => morse_code <= "011010101000"; -- 1 --
            when x"32"         => morse_code <= "010110101000"; -- 2 --
            when x"33"         => morse_code <= "010101101000"; -- 3 --
            when x"34"         => morse_code <= "010101011000"; -- 4 --
            when x"35"         => morse_code <= "010101010100"; -- 5 --
            when x"36"         => morse_code <= "100101010100"; -- 6 --
            when x"37"         => morse_code <= "101001010100"; -- 7 --
            when x"38"         => morse_code <= "101010010100"; -- 8 --
            when x"39"         => morse_code <= "101010100100"; -- 9 --
            when others         => morse_code <= "000000000000";
        end case;
    end process;
end Behavioral;
