-- =============================================================================

-- Modulo: pwm_generator.vhd (DRV8833 en modo Slow-Decay PWM)

-- Descripcion: Generador PWM dual de 8 bits a 19.53 kHz (>= 18 kHz fuera de

--              banda audible) desde el reloj de 50 MHz de la DE10-Lite.

--              Usa Slow-Decay PWM (recomendado para DRV8833 a bajas velocidades):

--                - Adelante ("10"): IN1 = '1',         IN2 = not PWM

--                - Reversa  ("01"): IN1 = not PWM,     IN2 = '1'

--                - Freno    ("00"): IN1 = '0',         IN2 = '0'

--              Esto mantiene torque lineal y suave incluso con duty bajos (30-50%).

-- =============================================================================

library ieee;

use ieee.std_logic_1164.all;

use ieee.numeric_std.all;



entity pwm_generator is

    generic (

        PRESCALER_MAX : integer := 9  -- Divide reloj entre 10 -> tick de 5 MHz (19.53 kHz)

    );

    port (

        clk      : in  std_logic;

        rst      : in  std_logic;

        mot_en   : in  std_logic;

        m_dir_in : in  std_logic_vector(3 downto 0);  -- Desde motor_controller.m_dir

        duty_izq : in  std_logic_vector(7 downto 0);

        duty_der : in  std_logic_vector(7 downto 0);

        drv_in   : out std_logic_vector(3 downto 0);  -- Hacia pin m_dir[3..0] (IN1..IN4 del DRV8833)

        pwm_izq  : out std_logic;                     -- Opcional (monitoreo)

        pwm_der  : out std_logic                      -- Opcional (monitoreo)

    );

end entity pwm_generator;



architecture rtl of pwm_generator is

    signal pre_cnt   : integer range 0 to PRESCALER_MAX := 0;

    signal pwm_cnt   : unsigned(7 downto 0) := (others => '0');

    signal pwm_izq_s : std_logic;

    signal pwm_der_s : std_logic;

begin

    process(clk)

    begin

        if rising_edge(clk) then

            if rst = '1' then

                pre_cnt <= 0;

                pwm_cnt <= (others => '0');

            else

                if pre_cnt = PRESCALER_MAX then

                    pre_cnt <= 0;

                    pwm_cnt <= pwm_cnt + 1;

                else

                    pre_cnt <= pre_cnt + 1;

                end if;

            end if;

        end if;

    end process;



    pwm_izq_s <= '1' when (mot_en = '1' and pwm_cnt < unsigned(duty_izq)) else '0';

    pwm_der_s <= '1' when (mot_en = '1' and pwm_cnt < unsigned(duty_der)) else '0';



    -- Slow-Decay PWM para DRV8833 (mayor torque a bajas velocidades):

    -- Motor Izquierdo: drv_in(3..2) = IN1, IN2

    process(mot_en, m_dir_in, pwm_izq_s, pwm_der_s)

    begin

        if mot_en = '0' then

            drv_in <= "0000";

        else

			-- Motor Izquierdo
			case m_dir_in(3 downto 2) is
				 when "10" =>
					  drv_in(3) <= pwm_izq_s;
					  drv_in(2) <= '0';
				 when "01" =>
					  drv_in(3) <= '0';
					  drv_in(2) <= pwm_izq_s;
				 when others =>
					  drv_in(3) <= '0';
					  drv_in(2) <= '0';
			end case;

			-- Motor Derecho
			case m_dir_in(1 downto 0) is
				 when "10" =>
					  drv_in(1) <= pwm_der_s;
					  drv_in(0) <= '0';
				 when "01" =>
					  drv_in(1) <= '0';
					  drv_in(0) <= pwm_der_s;
				 when others =>
					  drv_in(1) <= '0';
					  drv_in(0) <= '0';
			end case;

        end if;

    end process;



    -- Salidas PWM individuales (opcionales para depuracion)

    pwm_izq <= pwm_izq_s;

    pwm_der <= pwm_der_s;

end architecture rtl;

