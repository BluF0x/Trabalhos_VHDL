library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Candidato de integracao baseado no diagrama do slide 30.
-- Entra/proximo recebem pulsos tratados no top-level (sem debounce interno).
entity periferico is
    port (clock, reset : in std_logic;
          entra, proximo : in std_logic;
          chaves : in std_logic_vector(7 downto 0);
          ce_CPU, rw_CPU, bw_CPU, suspend_ack : in std_logic;
          data_out_CPU, d_address_CPU : in std_logic_vector(31 downto 0);
          txt_end_reset : in std_logic := '0';
          ce_perif, rw_perif, bw_perif : out std_logic;
          d_address_perif, data_out_perif : out std_logic_vector(31 downto 0);
          suspend, LED1, LED0 : out std_logic;
          dec_ddp : out std_logic_vector(7 downto 0);
          an : out std_logic_vector(3 downto 0));
end periferico;
architecture Behavioral of periferico is
    constant START_ADDR : unsigned(31 downto 0) := x"10010000";
    signal offset : unsigned(7 downto 0);
    signal char_in, write_byte : std_logic_vector(7 downto 0);
    signal rd_cmd, rd_next, wr_leds, wr_disp : std_logic;
    signal cmd_mostra, cmd_prox, addr_reset, addr_inc, capture_char, store_char : std_logic;
    signal ctrl_dspl, clear_display, fim_par, fim_entrada : std_logic;
    signal raw_flags, visible_flags : std_logic_vector(1 downto 0);
    signal dspl_reg_q : std_logic_vector(15 downto 0);
    signal end_text : std_logic;
    signal d3, d2, d1, d0 : std_logic_vector(5 downto 0);
    signal active_left, active_right, dp_left, dp_right : std_logic;
begin
    dec: entity work.decoder port map(d_address_CPU, ce_CPU, rw_CPU, bw_CPU, rd_cmd, rd_next, wr_leds, wr_disp);
    controle: entity work.fsm port map(
        clock=>clock, reset=>reset, entra=>entra, proximo=>proximo, chaves=>chaves,
        suspend_ack=>suspend_ack, wr_disp=>wr_disp, fim_par=>fim_par, fim_entrada=>fim_entrada,
        suspend=>suspend, cmd_mostra=>cmd_mostra, cmd_prox=>cmd_prox,
        txt_end_reset=>addr_reset, txt_end_en=>addr_inc, capture_char=>capture_char,
        store_char=>store_char, ctrl_dspl=>ctrl_dspl, clear_display=>clear_display);

    -- A CPU escreve flags antes do registrador de caracteres.
    fim_par <= '0' when raw_flags="11" else '1';
    -- Reserva sempre o ultimo byte do buffer para NULL.
    write_byte <= x"00" when offset=x"FF" else char_in;
    fim_entrada <= '1' when write_byte=x"00" else '0';
    ce_perif <= store_char;
    rw_perif <= '0' when store_char='1' else '1'; -- 0 = escrita, 1 = leitura
    bw_perif <= store_char;
    d_address_perif <= std_logic_vector(START_ADDR + resize(offset,32));
    data_out_perif <= x"000000" & write_byte when store_char='1' else
                      x"0000000" & "000" & cmd_mostra when rd_cmd='1' else
                      x"0000000" & "000" & cmd_prox when rd_next='1' else
                      (others=>'0');

    process(clock, reset)
    begin
        if reset='1' then
            offset <= (others=>'0'); char_in <= (others=>'0');
            raw_flags <= "00"; visible_flags <= "00"; dspl_reg_q <= (others=>'0'); end_text <= '0';
        elsif rising_edge(clock) then
            if addr_reset='1' or txt_end_reset='1' then offset <= (others=>'0');
            elsif addr_inc='1' and offset/=x"FF" then offset <= offset+1;
            end if;
            if capture_char='1' then char_in <= chaves; end if;
            if clear_display='1' then
                raw_flags <= "00"; visible_flags <= "00"; dspl_reg_q <= (others=>'0'); end_text <= '0';
            else
                if wr_leds='1' and ctrl_dspl='1' then raw_flags <= data_out_CPU(1 downto 0); end if;
                if wr_disp='1' and ctrl_dspl='1' then
                    -- NULL apos par completo: conserva o ultimo par visivel para marcar o fim.
                    if raw_flags/="00" then
                        dspl_reg_q <= data_out_CPU(15 downto 0);
                        visible_flags <= raw_flags;
                    end if;
                    end_text <= fim_par;
                end if;
            end if;
        end if;
    end process;

    -- 01 do software significa um caractere no byte alto, nao mascara fisica.
    active_left <= '1' when visible_flags="01" or visible_flags="11" else '0';
    active_right <= '1' when visible_flags="11" else '0';
    LED1 <= active_left and ctrl_dspl;
    LED0 <= active_right and ctrl_dspl;
    -- Segmentos ativos em zero; DP acende junto do ultimo caractere valido.
    dp_left <= '0' when end_text='1' and active_left='1' and active_right='0' else '1';
    dp_right <= '0' when end_text='1' and active_right='1' else '1';
    d3 <= active_left & dspl_reg_q(15 downto 12) & '1' when ctrl_dspl='1' else "110000";
    d2 <= active_left & dspl_reg_q(11 downto 8) & dp_left when ctrl_dspl='1' else "110000";
    d1 <= active_right & dspl_reg_q(7 downto 4) & '1' when ctrl_dspl='1' else "110000";
    d0 <= active_right & dspl_reg_q(3 downto 0) & dp_right when ctrl_dspl='1' else "110000";
    driver: entity work.dspl_drv port map(clock=>clock, reset=>reset, d3=>d3, d2=>d2, d1=>d1, d0=>d0, an=>an, dec_ddp=>dec_ddp);
end Behavioral;
