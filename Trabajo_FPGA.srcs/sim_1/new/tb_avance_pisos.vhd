----------------------------------------------------------------------------------
-- Testbench: tb_avance_pisos
-- Proyecto:  Trabajo_Ascensor_SED
--
-- Descripcion:
--   Verifica el contador de pisos (AVANCE_PISOS.vhd). El piso solo debe
--   cambiar cuando llega un pulso del temporizador, y en el sentido que
--   indica el motor ("01" sube, "10" baja, "00" parado).
--
--   Casos de prueba:
--     T1  Reset: el piso vuelve a 0.
--     T2  Motor subiendo pero sin pulso del temporizador: el piso no cambia.
--     T3  Subir de 0 a 3: un piso por cada pulso.
--     T4  Motor parado ("00") con pulso: el piso no cambia.
--     T5  Bajar de 3 a 0: un piso por cada pulso.
--     T6  Reset en mitad del movimiento: vuelve a 0 sin esperar al reloj.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_avance_pisos is
end tb_avance_pisos;

architecture Behavioral of tb_avance_pisos is

  component AVANCE_PISOS
    Port ( clk                   : in  std_logic;
           temporizador_ascensor : in  std_logic;
           reset                 : in  std_logic;
           motor                 : in  std_logic_vector(1 downto 0);
           piso_actual           : out std_logic_vector(1 downto 0));
  end component;

  constant CLK_PERIOD : time := 10 ns;

  signal clk          : std_logic := '0';
  signal reset        : std_logic := '0';
  signal temporizador : std_logic := '0';
  signal motor        : std_logic_vector(1 downto 0) := "00";
  signal piso_actual  : std_logic_vector(1 downto 0);
  signal fin_sim      : boolean := false;

begin

  uut: AVANCE_PISOS
    port map (clk                   => clk,
              temporizador_ascensor => temporizador,
              reset                 => reset,
              motor                 => motor,
              piso_actual           => piso_actual);

  clk <= not clk after CLK_PERIOD / 2 when not fin_sim else '0';

  estimulos: process
    variable fallos : natural := 0;

    -- Si la condicion es falsa, avisa y suma un fallo
    procedure comprobar(cond : boolean; msg : string) is
    begin
      if not cond then
        report "FALLO: " & msg severity error;
        fallos := fallos + 1;
      end if;
    end procedure;

    -- Espera n ciclos. Los estimulos se cambian en el flanco de BAJADA,
    -- asi nunca coinciden con el flanco de subida en el que lee el circuito.
    procedure esperar(n : natural) is
    begin
      for i in 1 to n loop
        wait until falling_edge(clk);
      end loop;
    end procedure;

    -- Simula lo que hara el Temporizador: un pulso de un solo ciclo
    procedure pulso_temporizador is
    begin
      temporizador <= '1';
      esperar(1);
      temporizador <= '0';
    end procedure;

  begin
    esperar(2);

    --------------------------------------------------------------------------
    report "T1: reset";
    reset <= '1';
    esperar(2);
    reset <= '0';
    esperar(1);
    comprobar(piso_actual = "00", "T1: tras el reset el piso deberia ser 0");

    --------------------------------------------------------------------------
    report "T2: motor subiendo sin pulso del temporizador";
    motor <= "01";
    esperar(10);
    comprobar(piso_actual = "00", "T2: el piso cambia sin pulso del temporizador");

    --------------------------------------------------------------------------
    report "T3: subir de 0 a 3";
    motor <= "01";
    for i in 1 to 3 loop
      pulso_temporizador;
      comprobar(unsigned(piso_actual) = to_unsigned(i, 2),
                "T3: tras el pulso " & integer'image(i) & " el piso no es " & integer'image(i));
    end loop;

    --------------------------------------------------------------------------
    report "T4: motor parado con pulso";
    motor <= "00";
    pulso_temporizador;
    comprobar(piso_actual = "11", "T4: el piso cambia con el motor parado");

    --------------------------------------------------------------------------
    report "T5: bajar de 3 a 0";
    motor <= "10";
    for i in 1 to 3 loop
      pulso_temporizador;
      comprobar(unsigned(piso_actual) = to_unsigned(3 - i, 2),
                "T5: tras el pulso " & integer'image(i) & " el piso no es " & integer'image(3 - i));
    end loop;

    --------------------------------------------------------------------------
    report "T6: reset en mitad del movimiento";
    motor <= "01";
    pulso_temporizador;
    pulso_temporizador;
    comprobar(piso_actual = "10", "T6: antes del reset el piso deberia ser 2");
    reset <= '1';
    wait for 2 ns;                   -- menos de medio ciclo: no hay flanco de reloj
    comprobar(piso_actual = "00", "T6: el reset no actua al momento (no es asincrono)");
    reset <= '0';
    motor <= "00";
    esperar(1);

    --------------------------------------------------------------------------
    esperar(5);
    if fallos = 0 then
      report "[OK] tb_avance_pisos: todos los casos superados";
    else
      report "[FALLO] tb_avance_pisos: " & integer'image(fallos) & " fallos" severity error;
    end if;
    fin_sim <= true;
    assert false report "Fin de la simulacion" severity failure;
    wait;
  end process estimulos;

end Behavioral;

