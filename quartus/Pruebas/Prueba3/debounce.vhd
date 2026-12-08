-- =============================================================================
-- Modulo: debounce.vhd
-- Descripcion: Filtro anti-rebote (~20 ms a 50 MHz) para boton RESET (KEY0)
--              de la FPGA DE10-Lite (activo en bajo -> salida rst_out activa en alto).
-- =============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity debounce is
    generic (
        CNT_MAX : integer := 1000000  -- 20 ms @ 50 MHz
    );
    port (
        clk      : in  std_logic;
        btn_in_n : in  std_logic;     -- KEY[0] activo en bajo en DE10-Lite
        rst_out  : out std_logic      -- Reset sincrono activo en alto
    );
end entity debounce;

architecture rtl of debounce is
    signal sync_0  : std_logic := '1';
    signal sync_1  : std_logic := '1';
    signal stable  : std_logic := '1';
    signal counter : integer range 0 to CNT_MAX := 0;
begin
    process(clk)
    begin
        if rising_edge(clk) then
            sync_0 <= btn_in_n;
            sync_1 <= sync_0;

            if sync_1 = stable then
                counter <= 0;
            else
                if counter = CNT_MAX then
                    stable  <= sync_1;
                    counter <= 0;
                else
                    counter <= counter + 1;
                end if;
            end if;
        end if;
    end process;

    -- Inversion: boton presionado (0) -> rst_out = '1'
    rst_out <= not stable;
end architecture rtl;
