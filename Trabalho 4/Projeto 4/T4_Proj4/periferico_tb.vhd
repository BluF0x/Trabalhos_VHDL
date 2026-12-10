library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Teste do periferico com CPU e RAM modeladas, sem FPGA ou BRAM.
entity periferico_tb is end periferico_tb;
architecture Behavioral of periferico_tb is
    signal clock, reset, entra, proximo : std_logic := '0';
    signal chaves : std_logic_vector(7 downto 0) := (others=>'0');
    signal ce_CPU, rw_CPU, bw_CPU, suspend_ack : std_logic := '0';
    signal data_out_CPU, d_address_CPU : std_logic_vector(31 downto 0) := (others=>'0');
    signal ce_perif, rw_perif, bw_perif, suspend, LED1, LED0 : std_logic;
    signal d_address_perif, data_out_perif : std_logic_vector(31 downto 0);
    signal dec_ddp : std_logic_vector(7 downto 0);
    signal an : std_logic_vector(3 downto 0);
    type buffer_type is array(0 to 255) of std_logic_vector(7 downto 0);
    signal ram : buffer_type := (others=>x"FF");
    signal writes : natural := 0;
    constant CHECK_SCAN : boolean := true; -- Verifica anodos e segmentos
	 constant BUTTON_RECOVERY : time := 500 ms;
    signal test_done : std_logic := '0';
begin
    clock <= not clock after 10 ns when test_done='0' else '0';
    dut: entity work.periferico port map(clock=>clock, reset=>reset, entra=>entra,
        proximo=>proximo, chaves=>chaves, ce_CPU=>ce_CPU, rw_CPU=>rw_CPU, bw_CPU=>bw_CPU,
        suspend_ack=>suspend_ack, data_out_CPU=>data_out_CPU, d_address_CPU=>d_address_CPU,
        txt_end_reset=>'0', ce_perif=>ce_perif, rw_perif=>rw_perif, bw_perif=>bw_perif,
        d_address_perif=>d_address_perif, data_out_perif=>data_out_perif,
        suspend=>suspend, LED1=>LED1, LED0=>LED0, dec_ddp=>dec_ddp, an=>an);
		 -- CPU suspende e retoma com atraso de um ciclo.
		 process(clock)
		 begin
			  if rising_edge(clock) then
					if reset='1' then suspend_ack<='0'; else suspend_ack<=suspend; end if;
			  end if;
		 end process;

		 -- Memoria de dados opera na borda de descida.
		 process(clock)
		 begin
			  if falling_edge(clock) then
					if ce_perif='1' then
						 assert suspend_ack='1' report "RAM sem suspend_ack" severity failure;
						 assert rw_perif='0' and bw_perif='1' report "Operacao RAM incorreta" severity failure;
						 assert d_address_perif(31 downto 8)=x"100100" report "Escrita fora do buffer" severity failure;
						 ram(to_integer(unsigned(d_address_perif(7 downto 0))))<=data_out_perif(7 downto 0);
						 writes<=writes+1;
					end if;
			  end if;
		 end process;
    stimulus: process
        procedure cycles(n: positive) is
        begin 
		  for i in 1 to n loop 
		  wait until falling_edge(clock); 
		  end loop; 
		  wait for 1 ns;
		  end;
		  
        procedure button(signal b: out std_logic; v: std_logic_vector(7 downto 0)) is
        begin 
		  
		  chaves<=v; 
		  b<='1'; 
		  cycles(2); 
		  b<='0'; 
		  wait for BUTTON_RECOVERY;
		  cycles(2); 
		  end;
		  
        procedure read_cmd(a: std_logic_vector(31 downto 0); expected: std_logic) is
        begin
            d_address_CPU<=a; ce_CPU<='1'; rw_CPU<='1'; bw_CPU<='0'; wait for 2 ns;
            assert data_out_perif(0)=expected and data_out_perif(31 downto 1)=(31 downto 1=>'0')
                report "Leitura de comando incorreta" severity failure;
            cycles(1); ce_CPU<='0'; cycles(1);
        end;
        procedure write_cpu(a,d: std_logic_vector(31 downto 0)) is
        begin
            d_address_CPU<=a; data_out_CPU<=d; ce_CPU<='1'; rw_CPU<='0'; bw_CPU<='0';
            cycles(1); ce_CPU<='0'; cycles(1);
        end;
        procedure scan_digit(a: std_logic_vector(3 downto 0); seg: std_logic_vector(7 downto 0)) is
        begin
            -- Driver original atualiza cada digito lentamente; nao confundir com MMIO.
            wait until an=a for 5 ms;
            assert an=a report "Timeout na varredura do display" severity failure;
            wait for 1 ns;
            assert dec_ddp=seg report "Segmentos/DP incorretos" severity failure;
            wait until falling_edge(clock);
        end;
		  
		  procedure check_idle_display is
        begin
            if CHECK_SCAN then
                scan_digit("0111", "00000000");
                scan_digit("1011", "00000000");
                scan_digit("1101", "00000000");
                scan_digit("1110", "00000000");
            end if;
        end;
		  
        procedure pair(f,d: std_logic_vector(31 downto 0)) is
        begin write_cpu(x"FFFF0008",f); write_cpu(x"FFFF000C",d); end;
    begin
	 
        reset<='1'; cycles(3); reset<='0'; cycles(3);
		  check_idle_display;
        read_cmd(x"FFFF0000",'0');
		  
        -- Entrada HELLO via Entra; Proximo nao deve escrever.
        button(entra,x"00"); assert suspend_ack='1' report "CPU nao suspendeu" severity failure;
        button(proximo,x"58"); assert writes=0 report "Proximo escreveu texto" severity failure;
        button(entra,x"48"); button(entra,x"45"); button(entra,x"4C");
        button(entra,x"4C"); button(entra,x"4F"); button(entra,x"00"); cycles(4);
        assert writes=6 and ram(0)=x"48" and ram(1)=x"45" and ram(2)=x"4C" and ram(3)=x"4C" and ram(4)=x"4F" and ram(5)=x"00" report "RAM HELLO incorreta" severity failure;
        assert suspend_ack='0' report "CPU nao retomou" severity failure;
		  check_idle_display;
        read_cmd(x"FFFF0000",'0'); -- entrada nao dispara exibicao
        button(entra,x"01"); read_cmd(x"FFFF0000",'1'); read_cmd(x"FFFF0004",'0');
        
		  
		  pair(x"00000003",x"00004845"); assert LED1='1' and LED0='1' report "LEDs HE" severity failure;
        
		  if CHECK_SCAN then
            scan_digit("0111", "10011001"); -- 4
            scan_digit("1011", "00000001"); -- 8
            scan_digit("1101", "10011001"); -- 4
            scan_digit("1110", "01001001"); -- 5
        end if;
		  
		  read_cmd(x"FFFF0000",'0'); read_cmd(x"FFFF0004",'0');
        button(proximo,x"00"); read_cmd(x"FFFF0004",'1');
        pair(x"00000003",x"00004C4C"); read_cmd(x"FFFF0004",'0');
        button(proximo,x"00"); read_cmd(x"FFFF0004",'1');
        pair(x"00000001",x"00004F00"); assert LED1='1' and LED0='0' report "LEDs O" severity failure;
        if CHECK_SCAN then
            scan_digit("0111", "10011001"); -- 4, DP apagado
            scan_digit("1011", "01110000"); -- F, DP aceso
        end if;
        read_cmd(x"FFFF0004",'0'); button(proximo,x"00"); read_cmd(x"FFFF0000",'0');
        assert LED1='0' and LED0='0' report "LEDs em espera" severity failure;
		  check_idle_display;
        report "PASS: HELLO entrada e exibicao" severity note;
        -- Entrada vazia: novo texto deve reiniciar endereco.
        button(entra,x"00"); button(entra,x"00"); cycles(4);
        assert writes=7 and ram(0)=x"00" report "NULL ou reinicio do endereco incorreto" severity failure;
        button(entra,x"01"); read_cmd(x"FFFF0000",'1');
        pair(x"00000000",x"00000000"); assert LED1='0' and LED0='0' report "LEDs texto vazio" severity failure;
        button(proximo,x"00"); read_cmd(x"FFFF0000",'0');
		  read_cmd(x"FFFF0004",'0');
        check_idle_display;
        report "PASS: texto vazio" severity note;
        -- Comprimento par: NULL em par separado, sem novo pedido apos o fim.
        button(entra,x"00"); button(entra,x"41"); button(entra,x"42"); button(entra,x"00"); cycles(4);
        assert writes=10 and ram(0)=x"41" and ram(1)=x"42" and ram(2)=x"00" report "RAM AB incorreta" severity failure;
        button(entra,x"01"); read_cmd(x"FFFF0000",'1'); pair(x"00000003",x"00004142");
        button(proximo,x"00"); read_cmd(x"FFFF0004",'1'); pair(x"00000000",x"00000000");
        
		  assert LED1='0' and LED0='0' report "LEDs incorretos apos NULL" severity failure;
        
		  if CHECK_SCAN then scan_digit("1110", "00100100"); end if; -- 2, DP aceso
        read_cmd(x"FFFF0004",'0'); button(proximo,x"00"); read_cmd(x"FFFF0000",'0');
		  read_cmd(x"FFFF0004",'0');
        check_idle_display;
		  report "PASS: comprimento par e NULL" severity note;
		  
        test_done<='1'; report "PASS: periferico_tb" severity note; wait;
    end process;
    
	 
	 watchdog: process
    begin 
	   wait until test_done='1' for 32 * BUTTON_RECOVERY + 50 ms;
        assert test_done='1' report "TIMEOUT periferico_tb" severity failure;
        wait;
    end process;
	 
	 
end Behavioral;