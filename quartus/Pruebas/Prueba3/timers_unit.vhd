-- =============================================================================

-- Modulo: timers_unit.vhd

-- Descripcion: Genera las banderas temporales para la FSM:

--              - ev_A: Atasco (permanece en S2_ESQUIVA o con los 4 sensores

--                      bloqueados por 4.0 s continuos sin liberarse).

--              - ev_T: Fin de maniobra temporizada (2.0 s en S4 y 2.0 s en S3

--                      para observar y medir claramente ambos estados).

-- =============================================================================

library ieee;

use ieee.std_logic_1164.all;

use ieee.numeric_std.all;



entity timers_unit is

    generic (

        STALL_CYCLES : integer := 200000000; -- 4.0 s @ 50 MHz (ajustar tambien en Robot.bdf)

        MAN_CYCLES   : integer := 100000000  -- 2.0 s @ 50 MHz (ajustar tambien en Robot.bdf)

    );

    port (

        clk      : in  std_logic;

        rst      : in  std_logic;

        tmr_en   : in  std_logic;

        stall_en : in  std_logic;

        state_in : in  std_logic_vector(2 downto 0);

        obs_vec  : in  std_logic_vector(3 downto 0);

        ev_A     : out std_logic;

        ev_T     : out std_logic

    );

end entity timers_unit;



architecture rtl of timers_unit is

    constant S2_ESQUIVA : std_logic_vector(2 downto 0) := "010";



    signal stall_cnt  : integer range 0 to STALL_CYCLES := 0;

    signal man_cnt    : integer range 0 to MAN_CYCLES   := 0;

    signal prev_state : std_logic_vector(2 downto 0)    := (others => '0');

    signal stall_flag : std_logic := '0';

    signal man_flag   : std_logic := '0';

begin

    process(clk)

    begin

        if rising_edge(clk) then

            if rst = '1' then

                stall_cnt  <= 0;

                man_cnt    <= 0;

                prev_state <= (others => '0');

                stall_flag <= '0';

                man_flag   <= '0';

            else

                -- 1. Detector de atasco (ev_A): 4.0 s continuos en S2 o con 4 sensores en 1

                if stall_en = '0' then

                    stall_cnt  <= 0;

                    stall_flag <= '0';

                elsif (state_in = S2_ESQUIVA) or (obs_vec = "1111") then

                    if stall_cnt = STALL_CYCLES then

                        stall_flag <= '1';

                    else

                        stall_cnt <= stall_cnt + 1;

                    end if;

                else

                    stall_cnt  <= 0;

                    stall_flag <= '0';

                end if;



                -- 2. Temporizador de maniobra S4 / S3 (ev_T): 2.0 s en cada estado

                if tmr_en = '0' or (state_in /= prev_state) then

                    man_cnt  <= 0;

                    man_flag <= '0';

                else

                    if man_cnt = MAN_CYCLES then

                        man_flag <= '1';

                    else

                        man_cnt  <= man_cnt + 1;

                        man_flag <= '0';

                    end if;

                end if;



                prev_state <= state_in;

            end if;

        end if;

    end process;



    ev_A <= stall_flag;

    ev_T <= man_flag;

end architecture rtl;

