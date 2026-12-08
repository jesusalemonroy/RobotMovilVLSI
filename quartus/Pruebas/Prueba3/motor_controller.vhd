library ieee;
use ieee.std_logic_1164.all;

entity motor_controller is
    port (
        state_in : in  std_logic_vector(2 downto 0);
        mot_en   : in  std_logic;
        ldr_vec  : in  std_logic_vector(3 downto 0);  -- (3)=FI,(2)=FD,(1)=I,(0)=D
        obs_vec  : in  std_logic_vector(3 downto 0);  -- (3)=FI,(2)=FD,(1)=I,(0)=D
        m_dir    : out std_logic_vector(3 downto 0);  -- IN1,IN2,IN3,IN4
        duty_izq : out std_logic_vector(7 downto 0);
        duty_der : out std_logic_vector(7 downto 0)
    );
end entity motor_controller;

architecture rtl of motor_controller is
    constant D_0              : std_logic_vector(7 downto 0) := x"00"; --   0% (Freno)
    constant VEL_BUSCAR       : std_logic_vector(7 downto 0) := x"B3"; --  70% (Estado 0)

    -- Constantes del Estado 1 (S1_SEGUIR)
    constant VEL_SEGUIR_IZQ   : std_logic_vector(7 downto 0) := x"BF"; --  75% (antes x"CC")
    constant VEL_SEGUIR_DER   : std_logic_vector(7 downto 0) := x"FF"; -- 100%
    constant VEL_CURVA_IZQ    : std_logic_vector(7 downto 0) := x"73"; --  45%
    constant VEL_CURVA_DER    : std_logic_vector(7 downto 0) := x"BF"; --  75%
    constant VEL_GIRO_LUZ_IZQ : std_logic_vector(7 downto 0) := x"BF"; --  75%
    constant VEL_GIRO_LUZ_DER : std_logic_vector(7 downto 0) := x"E6"; --  90%

    constant VEL_ESQUIVA      : std_logic_vector(7 downto 0) := x"B3"; --  70% (Estado 2)
    constant VEL_GIRO_ESQ     : std_logic_vector(7 downto 0) := x"B3"; --  70% (Estado 3)
    constant VEL_ESCAPE       : std_logic_vector(7 downto 0) := x"B3"; --  70% (Estado 4)
begin
    process(state_in, mot_en, ldr_vec, obs_vec)
        variable L_FI, L_FD, L_I, L_D : std_logic;
        variable O_FI, O_FD, O_I, O_D : std_logic;
    begin
        L_FI := not ldr_vec(1);  -- W13
        L_FD := not ldr_vec(3);  -- AB13
        L_I  := not ldr_vec(2);  -- AA14
        L_D  := not ldr_vec(0);  -- W12

        O_FI := obs_vec(1); -- Frontal Izquierdo
        O_FD := obs_vec(3); -- Frontal Derecho
        O_I  := obs_vec(0); -- Lateral Izquierdo
        O_D  := obs_vec(2); -- Lateral Derecho

        -- Valores por defecto seguros (frenado)
        m_dir    <= "0000";
        duty_izq <= D_0;
        duty_der <= D_0;

        if mot_en = '1' then
            case state_in is
                when "000" =>  -- S0: BUSCAR
                    m_dir    <= "0110";
                    duty_izq <= VEL_BUSCAR;
                    duty_der <= VEL_BUSCAR;

                when "001" =>  -- S1: SEGUIR (Compensado)
                    if L_FI = '1' and L_FD = '1' then
                        m_dir    <= "1010";
                        duty_izq <= VEL_SEGUIR_IZQ;
                        duty_der <= VEL_SEGUIR_DER;

                    elsif L_FI = '1' and L_FD = '0' then
                        m_dir    <= "1010";
                        duty_izq <= VEL_CURVA_IZQ;
                        duty_der <= VEL_SEGUIR_DER;

                    elsif L_FD = '1' and L_FI = '0' then
                        m_dir    <= "1010";
                        duty_izq <= VEL_SEGUIR_IZQ;
                        duty_der <= VEL_CURVA_DER;

                    elsif L_I = '1' and L_D = '0' then
                        m_dir    <= "0110";
                        duty_izq <= VEL_GIRO_LUZ_IZQ;
                        duty_der <= VEL_GIRO_LUZ_DER;

                    elsif L_D = '1' and L_I = '0' then
                        m_dir    <= "1001";
                        duty_izq <= VEL_GIRO_LUZ_IZQ;
                        duty_der <= VEL_GIRO_LUZ_DER;

                    else
                        m_dir    <= "1010";
                        duty_izq <= VEL_SEGUIR_IZQ;
                        duty_der <= VEL_SEGUIR_DER;
                    end if;

                when "010" =>  -- S2: ESQUIVA
                    if (O_FI = '1' and O_FD = '0') or (O_I = '1' and O_D = '0') then
                        m_dir    <= "1001";  -- Girar derecha
                        duty_izq <= VEL_ESQUIVA;
                        duty_der <= VEL_ESQUIVA;
                    else
                        m_dir    <= "0110";  -- Girar izquierda
                        duty_izq <= VEL_ESQUIVA;
                        duty_der <= VEL_ESQUIVA;
                    end if;

                when "011" =>  -- S3: GIRO_ESQ (hacia el lado libre)
                    if (O_I = '1' and O_D = '0') then
                        -- Obstaculo lateral izquierdo: girar a la derecha
                        m_dir    <= "1001";
                    elsif (O_D = '1' and O_I = '0') then
                        -- Obstaculo lateral derecho: girar a la izquierda
                        m_dir    <= "0110";
                    elsif (O_FI = '1' and O_FD = '0') then
                        -- Solo frontal izquierdo: girar a la derecha
                        m_dir    <= "1001";
                    else
                        -- Obstaculo derecho o ambos lados: girar a la izquierda
                        m_dir    <= "0110";
                    end if;
                    duty_izq <= VEL_GIRO_ESQ;
                    duty_der <= VEL_GIRO_ESQ;

                when "100" =>  -- S4: ESCAPE
                    m_dir    <= "0101";
                    duty_izq <= VEL_ESCAPE;
                    duty_der <= VEL_ESCAPE;

                when others => -- S5: META
                    m_dir    <= "0000";
                    duty_izq <= D_0;
                    duty_der <= D_0;
            end case;
        end if;
    end process;
end architecture rtl;