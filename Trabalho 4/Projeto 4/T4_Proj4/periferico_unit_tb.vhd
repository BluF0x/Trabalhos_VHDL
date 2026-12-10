library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- T4: teste unitario do periferico com selecao MMIO controlada pela FSM.
-- Emula controles da FSM e barramento da CPU, sem alterar o DUT.
-- As saidas ce_perif, rw_perif, bw_perif e suspend nao sao utilizadas
-- no perif_top atual; por isso ficam abertas neste teste.
entity periferico_unit_tb is
end periferico_unit_tb;

architecture Behavioral of periferico_unit_tb is
    signal clock, reset, entra, proximo : std_logic := '0';
    signal chaves : std_logic_vector(7 downto 0) := (others=>'0');
    signal ce_CPU, bw_CPU, suspend_ack : std_logic := '0';
    signal rw_CPU : std_logic := '1';
    signal data_out_CPU, d_address_CPU : std_logic_vector(31 downto 0) := (others=>'0');
    signal txt_end_reset, txt_end_en : std_logic := '0';
    signal ctrl_dspl, char_ff_en, dspl_reg_en : std_logic := '0';
    signal mostra_cmd, cmd_prox, cmd_mux, prox_mux : std_logic := '0';
    signal cmd_read, prox_read : std_logic := '0';
    signal cmd_pending, prox_pending : std_logic;
    signal cmd_switches_out : std_logic_vector(7 downto 0);
    signal d_address_perif, data_out_perif : std_logic_vector(31 downto 0);
    signal LED1, LED0 : std_logic;
    signal dec_ddp : std_logic_vector(7 downto 0);
    signal an : std_logic_vector(3 downto 0);
    signal test_stage : natural := 0;
    signal test_done : std_logic := '0';
    subtype byte_t is std_logic_vector(7 downto 0);
    subtype word_t is std_logic_vector(31 downto 0);
    type display_t is array (3 downto 0) of byte_t;
    constant IDLE_DISPLAY : display_t := (others=>x"00");
    constant AB_DISPLAY : display_t := (x"99",x"9F",x"99",x"25");
    constant AB_END_DISPLAY : display_t := (x"99",x"9F",x"99",x"24");
    constant E9_DISPLAY : display_t := (x"61",x"08",x"03",x"03");
    constant EMPTY_DISPLAY : display_t := (others=>x"03");
begin
    clock <= not clock after 10 ns when test_done='0' else '0';
    dut: entity work.periferico
        port map(clock=>clock, reset=>reset, entra=>entra, proximo=>proximo,
            chaves=>chaves, ce_CPU=>ce_CPU, rw_CPU=>rw_CPU, bw_CPU=>bw_CPU,
            suspend_ack=>suspend_ack, data_out_CPU=>data_out_CPU,
            d_address_CPU=>d_address_CPU, txt_end_reset=>txt_end_reset,
            txt_end_en=>txt_end_en, ctrl_dspl=>ctrl_dspl, char_ff_en=>char_ff_en,
            dspl_reg_en=>dspl_reg_en, mostra_cmd=>mostra_cmd, cmd_prox=>cmd_prox,
            cmd_mux=>cmd_mux, prox_mux=>prox_mux,
            cmd_read=>cmd_read, prox_read=>prox_read, cmd_pending=>cmd_pending,
            prox_pending=>prox_pending, cmd_switches_out=>cmd_switches_out,
            ce_perif=>open, rw_perif=>open,
            bw_perif=>open, d_address_perif=>d_address_perif,
            data_out_perif=>data_out_perif, suspend=>open, LED1=>LED1, LED0=>LED0,
            dec_ddp=>dec_ddp, an=>an);

    stimulus: process
        procedure tick is
        begin
            wait until rising_edge(clock);
            wait for 1 ns;
        end;
        procedure check(ok: boolean; msg: string) is
        begin
            assert ok report "FAIL PERIF: " & msg severity failure;
        end;
        procedure command(v: byte_t) is
        begin
            mostra_cmd<='0'; cmd_prox<='0';
            chaves<=v; cmd_mux<='1'; entra<='1'; tick;
            entra<='0'; cmd_mux<='0'; chaves<=x"55";
            wait for 1 ns;
            check(cmd_pending='1' and cmd_switches_out=v, "chaves/pedido nao retidos");
            check(data_out_perif=x"00000001", "mux do flip-flop Entra");
            tick;
            check(cmd_pending='1' and cmd_switches_out=v, "pedido deve permanecer ate leitura");
            cmd_read<='1'; tick; cmd_read<='0'; wait for 1 ns;
            check(cmd_pending='0' and data_out_perif=x"00000000", "pedido Entra nao limpo");
            check(cmd_switches_out=v, "registrador das chaves deve conservar valor");
        end;
        procedure write_pair(flags, value: word_t) is
        begin
            ce_CPU<='1'; rw_CPU<='0'; bw_CPU<='0';
            d_address_CPU<=x"FFFF0008"; data_out_CPU<=flags; char_ff_en<='1';
            tick; char_ff_en<='0'; ce_CPU<='0'; tick;
            d_address_CPU<=x"FFFF000C"; data_out_CPU<=value;
            ce_CPU<='1'; dspl_reg_en<='1'; tick;
            dspl_reg_en<='0'; ce_CPU<='0'; tick;
        end;
        procedure check_display(expected: display_t) is
            variable seen: std_logic_vector(3 downto 0) := (others=>'0');
            variable digit: integer range -1 to 3;
        begin
            for i in 1 to 8 loop
                wait on an for 5 ms;
                check(an'event,"timeout varredura");
                wait for 1 ns;
                case an is
                    when "0111" => digit:=3;
                    when "1011" => digit:=2;
                    when "1101" => digit:=1;
                    when "1110" => digit:=0;
                    when "1111" => digit:=-1;
                    when others => digit:=-1; check(false,"anodos invalidos");
                end case;
                if digit>=0 then
                    check(dec_ddp=expected(digit),"segmentos/DP etapa " & integer'image(test_stage) & " digito " & integer'image(digit));
                    seen(digit):='1';
                end if;
                exit when seen="1111";
            end loop;
            check(seen="1111","quatro digitos nao observados");
        end;
    begin
        reset<='1'; tick; tick; reset<='0'; tick;
        test_stage<=1;
        check(d_address_perif=x"10010000","endereco inicial");
        check(std_logic_vector'(LED1 & LED0)="00","LEDs apos reset");
        check_display(IDLE_DISPLAY);
        report "PASS PERIF: reset e display" severity note;

        test_stage<=2;
        command(x"FE"); command(x"FF");
        d_address_CPU<=x"FFFF0004";
        prox_mux<='1'; cmd_prox<='1'; proximo<='1'; tick;
        proximo<='0'; prox_mux<='0'; tick;
        check(prox_pending='1' and data_out_perif=x"00000001", "pedido Proximo retido");
        cmd_prox<='0'; wait for 1 ns;
        check(data_out_perif=x"00000000", "selecao Entra independente do endereco");
        cmd_prox<='1'; d_address_CPU<=x"FFFF0000"; wait for 1 ns;
        check(data_out_perif=x"00000001", "selecao Proximo independente do endereco");
        prox_read<='1'; tick; prox_read<='0'; wait for 1 ns;
        check(prox_pending='0' and data_out_perif=x"00000000", "pedido Proximo nao limpo");
        cmd_prox<='0';
        report "PASS PERIF: registradores FE/FF, Proximo e selecao pela FSM" severity note;

        test_stage<=3;
        suspend_ack<='0'; mostra_cmd<='1'; chaves<=x"41"; tick;
        check(data_out_perif=x"00000041", "mux das chaves depende apenas de mostra_cmd");
        suspend_ack<='1'; tick;
        check(data_out_perif=x"00000041" and d_address_perif=x"10010000","byte A");
        txt_end_en<='1'; tick; txt_end_en<='0'; chaves<=x"42"; tick;
        check(data_out_perif=x"00000042" and d_address_perif=x"10010001","byte B");
        txt_end_en<='1'; tick; txt_end_en<='0'; chaves<=x"00"; tick;
        check(data_out_perif=x"00000000" and d_address_perif=x"10010002","byte NULL");
        txt_end_reset<='1'; tick; txt_end_reset<='0'; tick;
        check(d_address_perif=x"10010000","reinicio do endereco");
        suspend_ack<='0'; mostra_cmd<='0'; tick;
        report "PASS PERIF: caminho de bytes e contador de endereco" severity note;

        test_stage<=4;
        ctrl_dspl<='1'; tick; write_pair(x"00000003",x"00004142");
        check(std_logic_vector'(LED1 & LED0)="11","LEDs dois caracteres");
        check_display(AB_DISPLAY);
        write_pair(x"00000000",x"00000000");
        check(std_logic_vector'(LED1 & LED0)="00","LEDs fim par");
        check_display(AB_END_DISPLAY);
        report "PASS PERIF: AB e preservacao no fim par" severity note;

        test_stage<=5;
        ctrl_dspl<='0'; tick; ctrl_dspl<='1'; tick;
        write_pair(x"00000001",x"0000E900");
        check(std_logic_vector'(LED1 & LED0)="10","LEDs um caractere");
        check_display(E9_DISPLAY);
        ctrl_dspl<='0'; tick; ctrl_dspl<='1'; tick;
        write_pair(x"00000000",x"00000000");
        check(std_logic_vector'(LED1 & LED0)="00","LEDs texto vazio");
        check_display(EMPTY_DISPLAY);
        ctrl_dspl<='0'; tick;
        check_display(IDLE_DISPLAY);
        test_stage<=6; test_done<='1';
        report "PASS: periferico isolado" severity note;
        wait;
    end process;
    watchdog: process
    begin
        wait until test_done='1' for 40 ms;
        assert test_done='1' report "FAIL PERIF: timeout" severity failure;
        wait;
    end process;
end Behavioral;
