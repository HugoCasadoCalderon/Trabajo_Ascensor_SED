----------------------------------------------------------------------------------
-- Testbench: tb_synchrnzr
-- Proyecto:  Trabajo_Ascensor_SED (Sistemas Electronicos Digitales, ETSIDI-UPM)
-- Rol:       Aseguramiento de la calidad (QA)
--
-- Descripcion:
--   Verifica el sincronizador (SYNCHRNZR.vhd). La entrada asincrona se cambia
--   en instantes que NO coinciden con el flanco del reloj (como haria un
--   pulsador real) y se comprueba que:
--     T1  La salida solo cambia en flancos de subida del reloj.
--     T2  La salida sigue a la entrada con una latencia de 3 ciclos.
--     T3  Una pulsacion larga se mantiene a la salida mientras dura.
--     T4  Un pulso muy corto (menor que un ciclo) no se pierde si coincide
--         con un flanco, y la salida dura ciclos completos.
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_synchrnzr is
end tb_synchrnzr;

architecture Behavioral of tb_synchrnzr is

  component SYNCHRNZR
    Port ( CLK      : in  std_logic;
           ASYNC_IN : in  std_logic;
           SYNC_OUT : out std_logic);
  end component;

  constant CLK_PERIOD : time    := 10 ns;
  constant LATENCIA   : natural := 3;   -- 2 biestables de sreg + registro de salida

  signal clk      : std_logic := '0';
  signal async_in : std_logic := '0';
  signal sync_out : std_logic;
  signal fin_sim  : boolean := false;
  signal errores  : natural := 0;

begin

  uut: SYNCHRNZR
    port map (CLK => clk, ASYNC_IN => async_in, SYNC_OUT => sync_out);

  clk <= not clk after CLK_PERIOD / 2 when not fin_sim else '0';

  -- T1: la salida solo puede cambiar justo en un flanco de subida
  vigilante: process(sync_out)
  begin
    if now > 0 ns and sync_out'event and not (clk = '1' and clk'last_event = 0 ns) then
      report "FALLO T1: SYNC_OUT cambia fuera del flanco de reloj" severity error;
      errores <= errores + 1;
    end if;
  end process vigilante;

  estimulos: process
    variable fallos : natural := 0;
    procedure comprobar(cond : boolean; msg : string) is
    begin
      if not cond then
        report "FALLO: " & msg severity error;
        fallos := fallos + 1;
      end if;
    end procedure;
  begin
    -- El sincronizador no tiene reset: se espera a que se llene de ceros
    for i in 1 to LATENCIA + 1 loop
      wait until rising_edge(clk);
    end loop;
    comprobar(sync_out = '0', "inicio: la salida deberia ser 0 con la entrada a 0");

    --------------------------------------------------------------------------
    report "T2: latencia de la salida respecto a la entrada";
    wait for 3 ns;                         -- cambio asincrono (no alineado al reloj)
    async_in <= '1';
    for i in 1 to LATENCIA - 1 loop
      wait until rising_edge(clk);
      wait for 1 ns;
      comprobar(sync_out = '0', "T2: la salida sube antes de " & integer'image(LATENCIA) & " ciclos");
    end loop;
    wait until rising_edge(clk);
    wait for 1 ns;
    comprobar(sync_out = '1', "T2: la salida no sube tras " & integer'image(LATENCIA) & " ciclos");

    --------------------------------------------------------------------------
    report "T3: pulsacion larga (se mantiene mientras dura)";
    for i in 1 to 20 loop
      wait until rising_edge(clk);
      wait for 1 ns;
      comprobar(sync_out = '1', "T3: la salida cae durante una pulsacion larga");
    end loop;
    wait for 4 ns;
    async_in <= '0';
    for i in 1 to LATENCIA loop
      wait until rising_edge(clk);
    end loop;
    wait for 1 ns;
    comprobar(sync_out = '0', "T3: la salida no vuelve a 0 al soltar");

    --------------------------------------------------------------------------
    report "T4: pulso corto (6 ns) que atraviesa un flanco de reloj";
    for i in 1 to 5 loop
      wait until rising_edge(clk);
    end loop;
    wait for 7 ns;                         -- 3 ns antes del siguiente flanco
    async_in <= '1';
    wait for 6 ns;                         -- termina 3 ns despues del flanco
    async_in <= '0';
    for i in 1 to LATENCIA - 1 loop
      wait until rising_edge(clk);
    end loop;
    wait for 1 ns;
    comprobar(sync_out = '1', "T4: el pulso corto se ha perdido");
    wait until rising_edge(clk);
    wait for 1 ns;
    comprobar(sync_out = '0', "T4: el pulso corto deberia durar un solo ciclo a la salida");

    --------------------------------------------------------------------------
    wait for 20 ns;
    if fallos + errores = 0 then
      report "[OK] tb_synchrnzr: todos los casos superados";
    else
      report "[FALLO] tb_synchrnzr: " & integer'image(fallos + errores) & " fallos" severity error;
    end if;
    fin_sim <= true;
    assert false report "Fin de la simulacion" severity failure;
    wait;
  end process estimulos;

end Behavioral;
