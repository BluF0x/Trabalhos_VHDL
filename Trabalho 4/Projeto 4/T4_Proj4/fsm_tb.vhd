library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- T4 / Projeto 4: teste unitario da FSM.
-- Usa pulsos ja tratados pelo debounce e emula somente a interface da CPU.
-- Nao substitui o teste integrado periferico_tb.
entity fsm_tb is
end fsm_tb;

architecture Behavioral of fsm_tb is
    signal clock, reset, entra, proximo : std_logic := '0';
    signal chaves : std_logic_vector(7 downto 0) := (others=>'0');
    signal cmd_pending, prox_pending : std_logic := '0';
    signal cmd_switches_in : std_logic_vector(7 downto 0) := (others=>'0');
    signal cmd_read, prox_read : std_logic;
    signal suspend_ack : std_logic := '0';
    signal d_address_CPU : std_logic_vector(31 downto 0) := (others=>'0');
    signal ce_CPU, bw_CPU : std_logic := '0';
    signal rw_CPU : std_logic := '1';
    signal ctrl_dspl, led_en, dspl_en, cmd_mux, prox_mux : std_logic;
    signal addr_reset, mostra_cmd, cmd_prox : std_logic;
    signal txt_end_reset, txt_end_en, suspend : std_logic;
    signal ce_per, rw_per, bw_per, d_addr_mux, d_out_mux : std_logic;
    signal data_out, mmio_addr : std_logic_vector(31 downto 0);
    signal test_stage : natural := 0;
    signal test_done : std_logic := '0';
begin
    clock <= not clock after 10 ns when test_done='0' else '0';

    dut: entity work.fsm
        port map(clock=>clock, reset=>reset, entra=>entra, proximo=>proximo,
            chaves=>chaves, ctrl_dspl=>ctrl_dspl, led_en=>led_en, dspl_en=>dspl_en,
            cmd_mux=>cmd_mux, prox_mux=>prox_mux, addr_reset=>addr_reset,
            mostra_cmd=>mostra_cmd, cmd_prox=>cmd_prox,
            cmd_pending=>cmd_pending, prox_pending=>prox_pending,
            cmd_switches_in=>cmd_switches_in, cmd_read=>cmd_read, prox_read=>prox_read,
            txt_end_reset=>txt_end_reset, txt_end_en=>txt_end_en,
            suspend_ack=>suspend_ack, suspend=>suspend,
            ce_per=>ce_per, rw_per=>rw_per, bw_per=>bw_per,
            data_out=>data_out, mmio_addr=>mmio_addr,
            d_addr_mux=>d_addr_mux, d_out_mux=>d_out_mux,
            d_address_CPU=>d_address_CPU, ce_CPU=>ce_CPU, rw_CPU=>rw_CPU, bw_CPU=>bw_CPU);

    stimulus: process
        procedure tick is
        begin
            wait until rising_edge(clock);
            wait for 1 ns;
        end;

        procedure check(ok: boolean; msg: string) is
        begin
            assert ok report "FAIL FSM: " & msg severity failure;
        end;

        procedure cpu_read(a, expected: std_logic_vector(31 downto 0)) is
        begin
            d_address_CPU <= a; ce_CPU <= '1'; rw_CPU <= '1'; bw_CPU <= '0';
            wait for 1 ns;
            check(d_out_mux='1' and d_addr_mux='1' and mmio_addr=a and data_out=expected,
                  "selecao/dado MMIO da FSM incorreto");
            if a=x"FFFF0000" then
                check(cmd_read='1' and prox_read='0', "leitura de comando");
            else
                check(cmd_read='0' and prox_read='1', "leitura de proximo");
            end if;
            tick;
            ce_CPU <= '0'; wait for 1 ns;
            check(cmd_read='0' and prox_read='0', "fim da leitura MMIO");
        end;

        procedure store_byte(v: std_logic_vector(7 downto 0)) is
        begin
            chaves <= v;
            entra <= '1';
            tick;
            entra <= '0';
            wait for 1 ns;
            check(suspend='1' and ce_per='1' and rw_per='0' and bw_per='1'
                  and mostra_cmd='1' and d_addr_mux='0' and d_out_mux='0',
                  "STORE_TEXT deve escrever um byte do texto");
            -- A BRAM recebe os sinais na borda de descida do clock.
            wait until falling_edge(clock);
            wait for 1 ns;
            check(suspend='1' and ce_per='1' and rw_per='0' and bw_per='1',
                  "escrita deve permanecer ativa na borda da BRAM");
            tick;
            if v /= x"00" then
                check(suspend='1' and txt_end_en='1' and ce_per='0',
                      "GO_NEXT_ADDR deve incrementar o endereco uma vez");
                tick;
                check(suspend='1' and txt_end_en='0' and ce_per='0',
                      "deve aguardar novo caractere");
            else
                check(suspend='0' and txt_end_en='0',
                      "NULL deve liberar CPU sem incrementar endereco");
            end if;
        end;

        procedure cpu_write(a: std_logic_vector(31 downto 0); is_led: boolean) is
        begin
            d_address_CPU <= a; ce_CPU <= '1'; rw_CPU <= '0'; bw_CPU <= '0';
            wait for 1 ns;
            if is_led then
                check(led_en='1' and dspl_en='0', "captura de LEDs durante SW");
            else
                check(dspl_en='1' and led_en='0', "captura do mostrador durante SW");
            end if;
            tick;
            ce_CPU <= '0';
            wait for 1 ns;
            check(led_en='0' and dspl_en='0', "captura deve durar um ciclo");
            tick;
        end;
    begin
        reset <= '1'; tick; tick;
        check(addr_reset='1' and suspend='0', "estado INIT");
        reset <= '0'; tick;
        test_stage <= 1;
        check(cmd_mux='1' and ctrl_dspl='0' and suspend='0', "CMD_IN apos reset");

        -- Valores emulados do datapath: leitura FE, FF e ausencia de pedido.
        cmd_pending <= '1'; cmd_switches_in <= x"FE";
        cpu_read(x"FFFF0000", x"000000FE");
        cmd_switches_in <= x"FF";
        cpu_read(x"FFFF0000", x"000000FF");
        cmd_pending <= '0';
        cpu_read(x"FFFF0000", x"00000000");
        report "PASS FSM: selecao MMIO FE/FF e ausencia de pedido" severity note;

        -- SW0=0, outras chaves em 1: comando Entrar Texto.
        test_stage <= 2;
        chaves <= x"FE"; entra <= '1'; tick; entra <= '0'; wait for 1 ns;
        check(suspend='1' and txt_end_reset='1' and mmio_addr=x"FFFF0000",
              "SW0=0 deve solicitar suspensao");
        -- A CPU pode demorar varios ciclos para confirmar a suspensao.
        for i in 1 to 5 loop
            tick;
            check(suspend='1' and txt_end_reset='1', "aguarda suspend_ack");
        end loop;
        suspend_ack <= '1'; tick;
        check(suspend='1' and txt_end_reset='0' and ce_per='0', "WAIT_TEXT_INPUT");
        report "PASS FSM: entrada no modo de gravacao e suspend_ack" severity note;

        test_stage <= 3;
        chaves <= x"58"; proximo <= '1'; tick; proximo <= '0'; wait for 1 ns;
        check(suspend='1' and ce_per='0' and txt_end_en='0', "Proximo nao grava texto");
        -- Forca um acesso aparente da CPU enquanto ela esta suspensa.
        -- A FSM deve manter o caminho de RAM e nao consumir pedidos MMIO.
        d_address_CPU <= x"FFFF0000"; ce_CPU <= '1'; rw_CPU <= '1';
        wait for 1 ns;
        check(cmd_read='0' and prox_read='0' and d_out_mux='0' and d_addr_mux='0',
              "MMIO nao pode interferir com RAM durante suspensao");
        store_byte(x"41");
        d_address_CPU <= x"FFFF0004"; wait for 1 ns;
        check(cmd_read='0' and prox_read='0' and d_out_mux='0' and d_addr_mux='0',
              "Proximo MMIO nao pode interferir com RAM durante suspensao");
        store_byte(x"42"); store_byte(x"00");
        ce_CPU <= '0';
        for i in 1 to 3 loop
            tick;
            check(suspend='0' and cmd_mux='0', "aguarda liberacao da CPU");
        end loop;
        suspend_ack <= '0'; tick;
        check(cmd_mux='1' and ctrl_dspl='0', "retorno ao CMD_IN");
        report "PASS FSM: gravacao de A, B e NULL" severity note;

        -- SW0=1: Mostrar Texto, sem suspender CPU.
        test_stage <= 4;
        chaves <= x"FF"; entra <= '1'; tick; entra <= '0'; wait for 1 ns;
        check(suspend='0' and ctrl_dspl='1', "SW0=1 deve mostrar texto");
        tick;
        -- Acesso de byte nao deve ser confundido com SW.
        d_address_CPU <= x"FFFF0008"; ce_CPU <= '1'; rw_CPU <= '0'; bw_CPU <= '1';
        wait for 1 ns;
        check(led_en='0', "ignorar escrita de byte em MMIO de palavra");
        tick; ce_CPU <= '0'; bw_CPU <= '0'; wait for 1 ns;
        cpu_write(x"FFFF0008", true);
        cpu_write(x"FFFF000C", false);

        test_stage <= 5;
        d_address_CPU <= x"FFFF0004"; ce_CPU <= '1'; rw_CPU <= '1'; tick;
        ce_CPU <= '0'; wait for 1 ns;
        check(prox_mux='1' and cmd_prox='1' and ctrl_dspl='1', "aguarda Proximo");
        cpu_read(x"FFFF0004", x"00000000");
        tick; proximo <= '1'; wait for 1 ns;
        check(prox_mux='1' and cmd_prox='1', "pedido Proximo independente do polling");
        tick; proximo <= '0'; wait for 1 ns;
        prox_pending <= '1';
        cpu_read(x"FFFF0004", x"00000001");
        prox_pending <= '0';
        cpu_read(x"FFFF0004", x"00000000");
        cpu_write(x"FFFF0008", true);
        cpu_write(x"FFFF000C", false);

        test_stage <= 6;
        d_address_CPU <= x"FFFF0000"; ce_CPU <= '1'; rw_CPU <= '1'; tick;
        ce_CPU <= '0'; wait for 1 ns;
        check(ctrl_dspl='1' and prox_mux='0' and cmd_mux='0', "aguarda fim do usuario");
        proximo <= '1'; tick; proximo <= '0'; wait for 1 ns;
        check(ctrl_dspl='0' and cmd_mux='1' and suspend='0', "retorno ao idle");
        test_stage <= 7;
        test_done <= '1';
        report "PASS: FSM isolada, gravacao e exibicao" severity note;
        wait;
    end process;

    watchdog: process
    begin
        wait until test_done='1' for 10 us;
        assert test_done='1' report "FAIL FSM: timeout" severity failure;
        wait;
    end process;
end Behavioral;
