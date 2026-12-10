library ieee;
use ieee.std_logic_1164.all;

-- Bloco de controle: entradas dos botoes ja tratadas (pulsos de um ciclo).
entity fsm is
    port (clock, reset : in std_logic;
          entra, proximo : in std_logic;
          chaves : in std_logic_vector(7 downto 0);
          suspend_ack, wr_disp, fim_par, fim_entrada : in std_logic;
          suspend, cmd_mostra, cmd_prox : out std_logic;
          txt_end_reset, txt_end_en, capture_char, store_char : out std_logic;
          ctrl_dspl, clear_display : out std_logic);
end fsm;
architecture Behavioral of fsm is
    type STATE is (INIT, CMD_IN, SUSPEND_CPU, WAIT_TEXT_INPUT,
                   STORE_TEXT, GO_NEXT_ADDR, RESUME_CPU, START_READ,
                   WAIT_TEXT_CPU, WAIT_FOR_USER, WAIT_LAST_USER);
    signal pst, nst : STATE;
begin
    process(clock, reset)
    begin
        if reset='1' then pst <= INIT;
        elsif rising_edge(clock) then pst <= nst;
        end if;
    end process;
    process(pst, entra, proximo, chaves, suspend_ack, wr_disp, fim_par, fim_entrada)
    begin
        nst <= pst;
        suspend <= '0'; cmd_mostra <= '0'; cmd_prox <= '0';
        txt_end_reset <= '0'; txt_end_en <= '0'; capture_char <= '0'; store_char <= '0';
        ctrl_dspl <= '0'; clear_display <= '0';
        case pst is
            when INIT =>
                txt_end_reset <= '1'; clear_display <= '1'; nst <= CMD_IN;
            when CMD_IN =>
                if entra='1' then
                    if chaves(0)='0' then nst <= SUSPEND_CPU;
                    else nst <= START_READ;
                    end if;
                end if;
            when SUSPEND_CPU =>
                suspend <= '1'; txt_end_reset <= '1';
                if suspend_ack='1' then nst <= WAIT_TEXT_INPUT; end if;
            when WAIT_TEXT_INPUT =>
                suspend <= '1';
                if entra='1' then capture_char <= '1'; nst <= STORE_TEXT; end if;
            when STORE_TEXT =>
                suspend <= '1'; store_char <= suspend_ack;
                if suspend_ack='1' then
                    if fim_entrada='1' then nst <= RESUME_CPU;
                    else nst <= GO_NEXT_ADDR;
                    end if;
                end if;
            when GO_NEXT_ADDR =>
                suspend <= '1'; txt_end_en <= '1'; nst <= WAIT_TEXT_INPUT;
            when RESUME_CPU =>
                if suspend_ack='0' then nst <= INIT; end if;
            when START_READ =>
                ctrl_dspl <= '1'; cmd_mostra <= '1';
                if wr_disp='1' then
                    if fim_par='1' then nst <= WAIT_LAST_USER;
                    else nst <= WAIT_FOR_USER;
                    end if;
                end if;
            when WAIT_TEXT_CPU =>
                ctrl_dspl <= '1'; cmd_prox <= '1';
                if wr_disp='1' then
                    if fim_par='1' then nst <= WAIT_LAST_USER;
                    else nst <= WAIT_FOR_USER;
                    end if;
                end if;
            when WAIT_FOR_USER =>
                ctrl_dspl <= '1';
                if proximo='1' then nst <= WAIT_TEXT_CPU; end if;
            when WAIT_LAST_USER =>
                ctrl_dspl <= '1';
                if proximo='1' then nst <= INIT; end if;
        end case;
    end process;
end Behavioral;
