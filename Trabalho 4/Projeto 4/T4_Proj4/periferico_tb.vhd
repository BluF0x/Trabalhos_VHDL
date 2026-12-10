library ieee;
use ieee.std_logic_1164.all;

-- T4 / Projeto 4: teste de integracao com CPU e BRAMs reais.
-- DUT: perif_top (FSM, periferico, MIPS_S_withBRAMs).
-- 10/12/2026: adaptacao do TB anterior para a interface da placa.
-- Executar cada TEST_CASE separadamente. Validacao em ISim pendente.
entity periferico_tb is
    generic (
        TEST_CASE : integer range 0 to 3 := 0;
        -- Debounce original: DIVISION_RATE=4_000_000, clock de 50 MHz.
        -- Reduzir somente se o divisor do DUT tambem for reduzido.
        BUTTON_RECOVERY : time := 2 us
		  
    );
end periferico_tb;

architecture Behavioral of periferico_tb is
    signal clock, reset, entra, proximo : std_logic := '0';
    signal chaves : std_logic_vector(7 downto 0) := (others=>'0');
    signal LED1, LED0 : std_logic;
    signal dec_ddp : std_logic_vector(7 downto 0);
    signal an : std_logic_vector(3 downto 0);
    signal test_done : std_logic := '0';
    signal test_stage : natural := 0;
    constant CLK_PERIOD : time := 20 ns;
    subtype byte_t is std_logic_vector(7 downto 0);
    type display_t is array (3 downto 0) of byte_t;
    constant IDLE_DISPLAY : display_t := (others=>x"00");
    -- Segmentos ativos em zero, DP ativo em zero.
    -- 4=99, 8=01, 5=49, C=63, F=71, E=61, 9=09.
    constant HE_DISPLAY : display_t := (x"99",x"01",x"99",x"49");
    constant LL_DISPLAY : display_t := (x"99",x"63",x"99",x"63");
    constant O_DISPLAY : display_t := (x"99",x"70",x"FF",x"FF");
    constant AB_DISPLAY : display_t := (x"99",x"9F",x"99",x"25");
    constant AB_END_DISPLAY : display_t := (x"99",x"9F",x"99",x"24");
    constant EMPTY_DISPLAY : display_t := (others=>x"03");
    constant E9_DISPLAY : display_t := (x"61",x"08",x"FF",x"FF");
begin
    clock <= not clock after CLK_PERIOD/2 when test_done='0' else '0';

    -- As portas an e dec_ddp do top devem ter as mesmas larguras de dspl_drv.
    dut: entity work.perif_top
	         generic map(DEBOUNCE_DIVISION_RATE => 8)
        port map(clock=>clock, reset=>reset, entra=>entra, proximo=>proximo,
                 chaves=>chaves, an=>an, dec_ddp=>dec_ddp,
                 led0=>LED0, led1=>LED1);

    stimulus: process
        procedure cycles(n: positive) is
        begin
            for i in 1 to n loop
                wait until falling_edge(clock);
            end loop;
            wait for 1 ns;
        end;

        procedure button(signal b: out std_logic; v: byte_t) is
        begin
            chaves <= v;
            cycles(2);
            b <= '1';
            cycles(2);
            b <= '0';
            wait for BUTTON_RECOVERY;
            cycles(2);
        end;

        procedure check_leds(expected: std_logic_vector(1 downto 0)) is
        begin
            assert (LED1 & LED0)=expected
                report "FAIL: LEDs incorretos, etapa " & integer'image(test_stage)
                severity failure;
        end;

        procedure check_display(expected: display_t;
                                mask: std_logic_vector(3 downto 0)) is
            variable seen: std_logic_vector(3 downto 0) := (others=>'0');
            variable digit: integer range -1 to 3;
        begin
            -- Amostra na proxima mudanca de anodo, nao o digito antigo.
            -- Driver original: aproximadamente 1 ms por digito.
            for i in 1 to 8 loop
                wait on an for 5 ms;
                assert an'event report "FAIL: timeout na varredura do display"
                    severity failure;
                wait for 1 ns;
                case an is
                    when "0111" => digit := 3;
                    when "1011" => digit := 2;
                    when "1101" => digit := 1;
                    when "1110" => digit := 0;
                    when "1111" => digit := -1; -- digito desabilitado
                    when others =>
                        digit := -1;
                        assert false report "FAIL: anodos invalidos" severity failure;
                end case;
                if digit >= 0 then
                    if mask(digit)='1' then
                        assert dec_ddp=expected(digit)
                            report "FAIL: segmentos/DP incorretos, etapa " &
                                integer'image(test_stage) & ", digito " & integer'image(digit)
                            severity failure;
                        seen(digit):='1';
                    end if;
                end if;
                exit when (seen and mask)=mask;
            end loop;
            assert (seen and mask)=mask report "FAIL: digitos esperados nao observados"
                severity failure;
        end;

        procedure check_idle is
        begin
            check_leds("00");
            check_display(IDLE_DISPLAY,"1111");
        end;

        procedure next_pair is
        begin
            button(proximo,x"00");
        end;
    begin
        reset<='1'; cycles(5); reset<='0'; cycles(5);
        test_stage<=1; cycles(1);
        check_idle;
        report "PASS: reset e display inicial" severity note;

        -- Entrada de texto: SW0=0, demais bits nao selecionam o modo.
        test_stage<=2; cycles(1);
        button(entra,x"FE");
        -- Proximo nao deve inserir X no buffer.
        button(proximo,x"58");
        case TEST_CASE is
            when 0 =>
                button(entra,x"48"); button(entra,x"45");
                button(entra,x"4C"); button(entra,x"4C"); button(entra,x"4F");
            when 1 =>
                button(entra,x"41"); button(entra,x"42");
            when 2 => null;
            when 3 => button(entra,x"E9");
        end case;
        button(entra,x"00"); -- NULL encerra a entrada.
        test_stage<=3; cycles(1);
        check_idle;

        -- Mostrar Texto: SW0=1, demais chaves em 1 (teste FE/FF).
        test_stage<=4; cycles(1);
        button(entra,x"FF");
                case TEST_CASE is
            when 0 =>
                check_leds("11"); check_display(HE_DISPLAY,"1111");
                test_stage<=5; cycles(1); next_pair;
                check_leds("11"); check_display(LL_DISPLAY,"1111");
                test_stage<=6; cycles(1); next_pair;
                check_leds("10"); check_display(O_DISPLAY,"1100");

            when 1 =>
                check_leds("11");
                check_display(AB_DISPLAY,"1111");

                test_stage<=5; cycles(1); next_pair;

                check_leds("00");
                check_display(AB_END_DISPLAY,"1111");

            when 2 =>
                check_leds("00");
                check_display(EMPTY_DISPLAY,"1111");

            when 3 =>
                check_leds("10"); check_display(E9_DISPLAY,"1100");
        end case;
        test_stage<=7; cycles(1);
        next_pair;
        check_idle;
        test_stage<=8; test_done<='1';
        report "PASS: Projeto 4 integrado, caso " & integer'image(TEST_CASE) severity note;
        wait;
    end process;

    watchdog: process
    begin
        wait until test_done='1' for 16*BUTTON_RECOVERY+100 ms;
        assert test_done='1' report "FAIL: timeout Projeto 4" severity failure;
        wait;
    end process;
end Behavioral;
