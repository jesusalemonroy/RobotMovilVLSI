-- =============================================================================
-- Modulo: fsm_robot.vhd
-- Descripcion: Maquina de Estados Finitos (FSM) principal de 6 estados
--              (S0=000 BUSCAR, S1=001 SEGUIR, S2=010 ESQUIVA, S3=011 GIRO_ESQ,
--               S4=100 ESCAPE, S5=101 META) con prioridad G > A > E > O > L.
--              Implementa exactamente las transiciones y salidas Moore del diseno.
-- =============================================================================
library ieee;
use ieee.std_logic_1164.all;

entity fsm_robot is
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;
        ev_L      : in  std_logic;
        ev_O      : in  std_logic;
        ev_E      : in  std_logic;
        ev_G      : in  std_logic;
        ev_A      : in  std_logic;
        ev_T      : in  std_logic;
        state_out : out std_logic_vector(2 downto 0);
        mot_en    : out std_logic;
        tmr_en    : out std_logic;
        stall_en  : out std_logic;
        goal_led  : out std_logic
    );
end entity fsm_robot;

architecture rtl of fsm_robot is
    constant S0_BUSCAR   : std_logic_vector(2 downto 0) := "000";
    constant S1_SEGUIR   : std_logic_vector(2 downto 0) := "001";
    constant S2_ESQUIVA  : std_logic_vector(2 downto 0) := "010";
    constant S3_GIRO_ESQ : std_logic_vector(2 downto 0) := "011";
    constant S4_ESCAPE   : std_logic_vector(2 downto 0) := "100";
    constant S5_META     : std_logic_vector(2 downto 0) := "101";

    signal q_reg  : std_logic_vector(2 downto 0) := S0_BUSCAR;
    signal d_next : std_logic_vector(2 downto 0);
begin
    -- Registro de estado (Flip-Flops D: Q2, Q1, Q0)
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                q_reg <= S0_BUSCAR;
            else
                q_reg <= d_next;
            end if;
        end if;
    end process;

    -- Logica combinacional de estado siguiente (Prioridad G > A > E > O > L)
    process(q_reg, ev_L, ev_O, ev_E, ev_G, ev_A, ev_T)
    begin
        case q_reg is
            when S0_BUSCAR | S1_SEGUIR | S2_ESQUIVA =>
                if ev_G = '1' then
                    d_next <= S5_META;
                elsif ev_A = '1' then
                    d_next <= S4_ESCAPE;
                elsif ev_E = '1' then
                    d_next <= S3_GIRO_ESQ;
                elsif ev_O = '1' then
                    d_next <= S2_ESQUIVA;
                elsif ev_L = '1' then
                    d_next <= S1_SEGUIR;
                else
                    d_next <= S0_BUSCAR;
                end if;

            when S3_GIRO_ESQ =>
					 if ev_G = '1' then
						  d_next <= S5_META;
					 elsif ev_T = '1' then
						  d_next <= S0_BUSCAR;
					 else
						  d_next <= S3_GIRO_ESQ;
					 end if;

            when S4_ESCAPE =>
					 if ev_G = '1' then
						  d_next <= S5_META;
					 elsif ev_T = '1' then
						  d_next <= S3_GIRO_ESQ; -- Retrocede 1.2 s y luego gira 1.2 s
					 else
						  d_next <= S4_ESCAPE;
					 end if;

            when S5_META =>
                d_next <= S5_META;  -- Enclavado hasta RESET

            when others =>
                d_next <= S0_BUSCAR;
        end case;
    end process;

    -- Salidas Moore (ecuaciones minimizadas desde Q2, Q1, Q0)
    state_out <= q_reg;
    goal_led  <= q_reg(2) and q_reg(0);                                    -- Q2 · Q0
    mot_en    <= (not q_reg(2)) or (not q_reg(0));                         -- Q2' + Q0'
    tmr_en    <= (q_reg(1) and q_reg(0)) or (q_reg(2) and (not q_reg(0))); -- Q1·Q0 + Q2·Q0'
    stall_en  <= not q_reg(2);                                             -- Q2'
end architecture rtl;
