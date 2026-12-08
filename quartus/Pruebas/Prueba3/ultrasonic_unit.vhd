-- =============================================================================

-- Modulo: ultrasonic_unit.vhd

-- Descripcion: Controlador secuencial (round-robin) para 4 sensores ultrasonicos

--              HC-SR04 a 50 MHz. Dispara un sensor cada 60 ms para evitar

--              interferencia acustica y cubrir el pulso de timeout (~38 ms).

--              Umbral configurado: 1.7 cm a 10.0 cm (ECHO entre 100 us y 583 us).

--              Indice de vectores: (3)=FI, (2)=FD, (1)=I, (0)=D.

-- =============================================================================

library ieee;

use ieee.std_logic_1164.all;

use ieee.numeric_std.all;



entity ultrasonic_unit is

    generic (

        TRIG_CYCLES   : integer := 500;      -- 10 us @ 50 MHz

        PERIOD_CYCLES : integer := 3000000;  -- 60 ms por canal @ 50 MHz

        MIN_ECHO      : integer := 5000;     -- 100 us (~1.7 cm, filtro ruido)

        OBS_THRESH    : integer := 29160     -- 583 us (~10.0 cm, obstaculo)

    );

    port (

        clk      : in  std_logic;

        rst      : in  std_logic;

        echo_vec : in  std_logic_vector(3 downto 0);

        trig_vec : out std_logic_vector(3 downto 0);

        obs_vec  : out std_logic_vector(3 downto 0)

    );

end entity ultrasonic_unit;



architecture rtl of ultrasonic_unit is

    signal ch_idx         : integer range 0 to 3 := 0;

    signal period_cnt     : integer range 0 to PERIOD_CYCLES := 0;

    signal echo_cnt       : integer range 0 to PERIOD_CYCLES := 0;

    signal echo_sync_0    : std_logic_vector(3 downto 0) := (others => '0');

    signal echo_sync_1    : std_logic_vector(3 downto 0) := (others => '0');

    signal echo_prev      : std_logic := '0';

    signal echo_seen      : std_logic := '0';

    signal got_valid_edge : std_logic := '0';

    signal obs_reg        : std_logic_vector(3 downto 0) := (others => '0');

    signal trig_reg       : std_logic_vector(3 downto 0) := (others => '0');

begin

    process(clk)

        variable cur_echo : std_logic;

    begin

        if rising_edge(clk) then

            if rst = '1' then

                ch_idx         <= 0;

                period_cnt     <= 0;

                echo_cnt       <= 0;

                echo_sync_0    <= (others => '0');

                echo_sync_1    <= (others => '0');

                echo_prev      <= '0';

                echo_seen      <= '0';

                got_valid_edge <= '0';

                obs_reg        <= (others => '0');

                trig_reg       <= (others => '0');

            else

                -- Doble sincronizador para entradas externas ECHO

                echo_sync_0 <= echo_vec;

                echo_sync_1 <= echo_sync_0;

                cur_echo    := echo_sync_1(ch_idx);



                -- Generacion de pulso TRIG de 10 us en el canal activo

                trig_reg <= (others => '0');

                if period_cnt < TRIG_CYCLES then

                    trig_reg(ch_idx) <= '1';

                end if;



                -- Medicion del ancho de pulso ECHO solo despues de terminar TRIG

                if period_cnt >= TRIG_CYCLES then

                    if echo_prev = '0' and cur_echo = '1' and got_valid_edge = '0' then

                        echo_cnt  <= 1;

                        echo_seen <= '1';

                    elsif cur_echo = '1' and echo_seen = '1' then

                        if echo_cnt < PERIOD_CYCLES then

                            echo_cnt <= echo_cnt + 1;

                        end if;

                    elsif echo_prev = '1' and cur_echo = '0' and echo_seen = '1' then

                        -- Flanco de bajada: evaluar distancia (1.7 cm a 10.0 cm)

                        if (echo_cnt >= MIN_ECHO) and (echo_cnt <= OBS_THRESH) then

                            obs_reg(ch_idx) <= '1';

                        else

                            obs_reg(ch_idx) <= '0';

                        end if;

                        echo_cnt       <= 0;

                        echo_seen      <= '0';

                        got_valid_edge <= '1';

                    end if;

                end if;

                echo_prev <= cur_echo;



                -- Avance al siguiente sensor cada 60 ms

                if period_cnt = PERIOD_CYCLES - 1 then

                    if got_valid_edge = '0' then

                        obs_reg(ch_idx) <= '0';

                    end if;



                    period_cnt     <= 0;

                    echo_cnt       <= 0;

                    echo_prev      <= '0';

                    echo_seen      <= '0';

                    got_valid_edge <= '0';



                    if ch_idx = 3 then

                        ch_idx <= 0;

                    else

                        ch_idx <= ch_idx + 1;

                    end if;

                else

                    period_cnt <= period_cnt + 1;

                end if;

            end if;

        end if;

    end process;



    trig_vec <= trig_reg;

    obs_vec  <= obs_reg;

end architecture rtl;

