----------------------------------------------------------------------------------
-- Testbench: tb_fsm
-- Proyecto:  Trabajo_Ascensor_SED
--
-- Descripcion:
--   Verifica la maquina de estados del ascensor (fsm.vhd), sin el resto de
--   bloques. El testbench hace de todo lo que rodea a la fsm:
--     - de los botones:      genera llamada_piso y piso_solicitado
--     - del Temporizador:    genera fin_puerta cuando quiere
--     - de AVANCE_PISOS:     cambia piso_actual a mano
--
--   Casos de prueba:
--     T1  Reset: REPOSO (puerta abierta, motor parado, temporizador apagado).
--     T2  Llamada al mismo piso: no hace nada.
--     T3  Llamada a otro piso: cierra puertas y espera a fin_puerta.
--     T4  Fin de cerrar puertas: el motor sube.
--     T5  Llegada al piso pedido: el motor para y se abren las puertas.
--     T6  Fin de abrir puertas: vuelve a REPOSO.
--     T7  Llamada a un piso inferior: el motor baja.
--     T8  Llamada durante el movimiento: se ignora.
--     T9  Reset en mitad del movimiento: vuelve a REPOSO.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_fsm is
end tb_fsm;

architecture Behavioral of tb_fsm is

  component fsm
    Port ( CLK             : in  std_logic;
           reset           : in  std_logic;
           llamada_piso    : in  std_logic;
           piso_solicitado : in  std_logic_vector(1 downto 0);
           piso_actual     : in  std_logic_vector(1 downto 0);
           fin_puerta      : in  std_logic;
           motor           : out std_logic_vector(1 downto 0);
           puerta          : out std_logic;
           hab_puerta      : out std_logic;
           piso_obj        : out std_logic_vector(1 downto 0));
  end component;

  constant CLK_PERIOD : time := 10 ns;

  -- Entradas de la fsm (las maneja el testbench)
  signal clk             : std_logic := '0';
  signal reset           : std_logic := '0';
  signal llamada_piso    : std_logic := '0';
  signal piso_solicitado : std_logic_vector(1 downto 0) := "00";
  signal piso_actual     : std_logic_vector(1 downto 0) := "00";
  signal fin_puerta      : std_logic := '0';

  -- Salidas de la fsm (las comprueba el testbench)
  signal motor      : std_logic_vector(1 downto 0);
  signal puerta     : std_logic;
  signal hab_puerta : std_logic;
  signal piso_obj   : std_logic_vector(1 downto 0);

  signal fin_sim : boolean := false;

begin

  uut: fsm
    port map (CLK             => clk,
              reset           => reset,
              llamada_piso    => llamada_piso,
              piso_solicitado => piso_solicitado,
              piso_actual     => piso_actual,
              fin_puerta      => fin_puerta,
              motor           => motor,
              puerta          => puerta,
              hab_puerta      => hab_puerta,
              piso_obj        => piso_obj);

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

    -- Espera n ciclos (los estimulos se cambian en el flanco de BAJADA)
    procedure esperar(n : natural) is
    begin
      for i in 1 to n loop
        wait until falling_edge(clk);
      end loop;
    end procedure;

    -- Hace de los botones: pide un piso con un pulso de un ciclo
    procedure llamar(piso : std_logic_vector(1 downto 0)) is
    begin
      piso_solicitado <= piso;
      llamada_piso    <= '1';
      esperar(1);
      llamada_piso    <= '0';
    end procedure;

    -- Hace del Temporizador de puertas: pulso de un ciclo en fin_puerta
    procedure terminar_puerta is
    begin
      fin_puerta <= '1';
      esperar(1);
      fin_puerta <= '0';
    end procedure;

    -- Comprueba de una vez las tres salidas principales
    procedure comprobar_salidas(m : std_logic_vector(1 downto 0);
                                p : std_logic;
                                h : std_logic;
                                prueba : string) is
    begin
      comprobar(motor = m,      prueba & ": valor de motor incorrecto");
      comprobar(puerta = p,     prueba & ": valor de puerta incorrecto");
      comprobar(hab_puerta = h, prueba & ": valor de hab_puerta incorrecto");
    end procedure;

  begin
    esperar(2);

    --------------------------------------------------------------------------
    report "T1: reset";
    reset <= '1';
    esperar(2);
    reset <= '0';
    esperar(1);
    -- REPOSO: motor parado, puerta abierta, temporizador de puerta apagado
    comprobar_salidas("00", '1', '0', "T1");
    comprobar(piso_obj = "00", "T1: piso_obj deberia ser 0 tras el reset");

    --------------------------------------------------------------------------
    report "T2: llamada al mismo piso en el que esta";
    piso_actual <= "00";
    llamar("00");
    esperar(3);
    comprobar_salidas("00", '1', '0', "T2 (deberia seguir en REPOSO)");

    --------------------------------------------------------------------------
    report "T3: llamada al piso 2 (cierra puertas)";
    llamar("10");
    -- CERRANDO_PUERTAS: arranca el temporizador, puerta ya no esta abierta
    comprobar_salidas("00", '0', '1', "T3");
    comprobar(piso_obj = "10", "T3: piso_obj deberia ser 2");
    -- Sin fin_puerta no debe moverse aunque pasen ciclos
    esperar(5);
    comprobar_salidas("00", '0', '1', "T3 (esperando a fin_puerta)");

    --------------------------------------------------------------------------
    report "T4: fin de cerrar puertas (empieza a subir)";
    terminar_puerta;
    -- MOVIENDOSE: piso_actual (0) < objetivo (2) -> sube
    comprobar_salidas("01", '0', '0', "T4");

    --------------------------------------------------------------------------
    report "T5: pasa por el piso 1 y llega al 2";
    esperar(3);
    piso_actual <= "01";               -- AVANCE_PISOS ha subido un piso
    esperar(1);
    comprobar_salidas("01", '0', '0', "T5 (en el piso 1 debe seguir subiendo)");
    esperar(3);
    piso_actual <= "10";               -- llega al piso pedido
    esperar(1);
    -- ABRIENDO_PUERTAS: motor parado y temporizador de puerta en marcha
    comprobar_salidas("00", '0', '1', "T5 (al llegar debe abrir puertas)");
    esperar(3);
    comprobar_salidas("00", '0', '1', "T5 (esperando a fin_puerta)");

    --------------------------------------------------------------------------
    report "T6: fin de abrir puertas (vuelve a REPOSO)";
    terminar_puerta;
    comprobar_salidas("00", '1', '0', "T6");

    --------------------------------------------------------------------------
    report "T7: llamada al piso 0 desde el 2 (baja)";
    llamar("00");
    comprobar(piso_obj = "00", "T7: piso_obj deberia ser 0");
    terminar_puerta;
    comprobar_salidas("10", '0', '0', "T7 (deberia bajar)");

    --------------------------------------------------------------------------
    report "T8: llamada al piso 3 mientras baja (se ignora)";
    llamar("11");
    comprobar(piso_obj = "00", "T8: una llamada durante el movimiento cambia el objetivo");
    comprobar_salidas("10", '0', '0', "T8 (deberia seguir bajando)");
    piso_actual <= "00";               -- termina el viaje
    esperar(1);
    terminar_puerta;
    comprobar_salidas("00", '1', '0', "T8 (deberia acabar en REPOSO)");

    --------------------------------------------------------------------------
    report "T9: reset en mitad del movimiento";
    llamar("11");
    terminar_puerta;
    comprobar_salidas("01", '0', '0', "T9 (antes del reset deberia subir)");
    reset <= '1';
    wait for 2 ns;                     -- sin esperar a un flanco: reset asincrono
    comprobar_salidas("00", '1', '0', "T9 (tras el reset deberia estar en REPOSO)");
    comprobar(piso_obj = "00", "T9: piso_obj deberia volver a 0");
    esperar(1);
    reset <= '0';

    --------------------------------------------------------------------------
    esperar(5);
    if fallos = 0 then
      report "[OK] tb_fsm: todos los casos superados";
    else
      report "[FALLO] tb_fsm: " & integer'image(fallos) & " fallos" severity error;
    end if;
    fin_sim <= true;
    assert false report "Fin de la simulacion" severity failure;
    wait;
  end process estimulos;

end Behavioral;