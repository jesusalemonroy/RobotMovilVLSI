-- =============================================================================

-- Modulo: sensor_preprocessor.vhd

-- Descripcion: Preprocesador combinacional de eventos (L, O, E, G) a partir de

--              4 LDR (con comparador LM339) y 4 banderas ultrasonicas.

--              Incluye filtro temporal de ~0.5 s para la bandera de Meta (ev_G).

--              ldr_vec: (3)=L_FI, (2)=L_FD, (1)=L_I, (0)=L_D (activos en bajo)

--              obs_vec: (3)=O_FI, (2)=O_FD, (1)=O_I, (0)=O_D

--              - ev_E (S3): (O_FI or O_FD) and (O_I or O_D) (min. 1 frontal y 1 lateral)

--              - ev_G (S5): L_FI and L_FD (ambos LDR frontales por 0.5 s)

-- =============================================================================

library ieee;

use ieee.std_logic_1164.all;

use ieee.numeric_std.all;



entity sensor_preprocessor is

    generic (

        GOAL_HOLD_CYCLES : integer := 25000000  -- 0.5 s @ 50 MHz

    );

    port (

        clk     : in  std_logic;

        rst     : in  std_logic;

        ldr_vec : in  std_logic_vector(3 downto 0);

        obs_vec : in  std_logic_vector(3 downto 0);

        ev_L    : out std_logic;

        ev_O    : out std_logic;

        ev_E    : out std_logic;

        ev_G    : out std_logic

    );

end entity sensor_preprocessor;



architecture rtl of sensor_preprocessor is

    signal L_FI, L_FD, L_I, L_D   : std_logic;

    signal O_FI, O_FD, O_I, O_D   : std_logic;

    signal goal_raw               : std_logic;

    signal goal_cnt               : integer range 0 to GOAL_HOLD_CYCLES := 0;

    signal goal_filtered          : std_logic := '0';

begin

    -- LDR activos en bajo desde comparador LM339 (0 = luz detectada -> '1' interno)
    L_FI <= not ldr_vec(1);  -- W13 (Frontal Izquierdo)
    L_FD <= not ldr_vec(3);  -- AB13 (Frontal Derecho)
    L_I  <= not ldr_vec(2);  -- AA14 (Lateral Izquierdo)
    L_D  <= not ldr_vec(0);  -- W12 (Lateral Derecho)


    O_FI <= obs_vec(1); -- 1

    O_FD <= obs_vec(3); -- 3

    O_I  <= obs_vec(0); -- 0
    
	 O_D  <= obs_vec(2); -- 2

	


    -- Ecuaciones combinacionales de eventos

   -- Ecuaciones combinacionales de eventos
    ev_L     <= L_FD or L_I or L_D;       -- Incluye L_FI para no perder deteccion
    ev_O     <= O_FI or O_FD;                     -- Obstaculo frontal
    ev_E     <= (O_FI or O_FD) and (O_I or O_D);  -- Minimo 1 frontal y 1 lateral

    -- Condicion de Meta (G):
    -- 1) Saturacion de los 4 LDR, o
    -- 2) Ambos LDR frontales + ambos ultrasonicos frontales pegados a la base del foco
    goal_raw <= (L_FI and L_FD)



    -- Filtro anti-falsos positivos de 0.5 s para Meta (G)

    process(clk)

    begin

        if rising_edge(clk) then

            if rst = '1' then

                goal_cnt      <= 0;

                goal_filtered <= '0';

            else

                if goal_raw = '1' then

                    if goal_cnt = GOAL_HOLD_CYCLES then

                        goal_filtered <= '1';

                    else

                        goal_cnt <= goal_cnt + 1;

                    end if;

                else

                    goal_cnt      <= 0;

                    goal_filtered <= '0';

                end if;

            end if;

        end if;

    end process;



    ev_G <= goal_filtered;

end architecture rtl;

