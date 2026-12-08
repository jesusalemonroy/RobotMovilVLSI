-- =============================================================================
-- Modulo: display_7seg.vhd
-- Descripcion: Visualizacion de depuracion para la FPGA DE10-Lite:
--              - HEX0: Numero de estado actual (0 a 5, activo en bajo).
--              - HEX1: Decena aproximada de % duty cycle (0, 3, 4, 6, 7, 8).
--              - LEDR: [2..0]=Q2..Q0, [3]=L, [4]=O, [5]=A, [9]=GOAL_LED.
-- =============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity display_7seg is
    port (
        state_in : in  std_logic_vector(2 downto 0);
        duty_izq : in  std_logic_vector(7 downto 0);
        ev_G     : in  std_logic;
        ev_A     : in  std_logic;
        ev_O     : in  std_logic;
        ev_L     : in  std_logic;
        hex0     : out std_logic_vector(6 downto 0);
        hex1     : out std_logic_vector(6 downto 0);
        ledr     : out std_logic_vector(9 downto 0)
    );
end entity display_7seg;

architecture rtl of display_7seg is
    function to_7seg(d : integer) return std_logic_vector is
    begin
        -- Displays de la DE10-Lite son anodo comun (activo en bajo: gfedcba)
        case d is
            when 0 => return "1000000";
            when 1 => return "1111001";
            when 2 => return "0100100";
            when 3 => return "0110000";
            when 4 => return "0011001";
            when 5 => return "0010010";
            when 6 => return "0000010";
            when 7 => return "1111000";
            when 8 => return "0000000";
            when 9 => return "0010000";
            when others => return "1111111";
        end case;
    end function;
begin
    -- HEX0: Estado 0..5
    hex0 <= to_7seg(to_integer(unsigned(state_in)));

    -- HEX1: Decena de % duty (aprox: duty_izq * 10 / 256)
    process(duty_izq)
        variable d_val : integer range 0 to 255;
    begin
        d_val := to_integer(unsigned(duty_izq));
        if d_val = 0 then
            hex1 <= to_7seg(0);
        elsif d_val < 100 then
            hex1 <= to_7seg(3);
        elsif d_val < 135 then
            hex1 <= to_7seg(4);
        elsif d_val < 175 then
            hex1 <= to_7seg(6);
        elsif d_val < 200 then
            hex1 <= to_7seg(7);
        else
            hex1 <= to_7seg(8);
        end if;
    end process;

    -- LEDs de depuracion en DE10-Lite
    ledr(2 downto 0) <= state_in;
    ledr(3)          <= ev_L;
    ledr(4)          <= ev_O;
    ledr(5)          <= ev_A;
    ledr(8 downto 6) <= "000";
    ledr(9)          <= ev_G;
end architecture rtl;
