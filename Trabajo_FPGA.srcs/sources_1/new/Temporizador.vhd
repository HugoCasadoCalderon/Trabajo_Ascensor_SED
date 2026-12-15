----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 08.12.2026 20:08:20
-- Design Name: 
-- Module Name: Temporizador - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
--Bloque que sirve para la gestión de tiempos tanto del movimiento del ascensor como
--del tiempo de apertura y cierre de puertas
entity Temporizador is
Generic (
      -- Reloj de 100 MHz
      CICLOS_ASCENSOR : natural := 500_000_00; -- Tiempo en cmbiar entre plantas: 5 segundos a 100 MHz 
      CICLOS_PUERTA : natural := 1_000_000_000 --Tiempo de maniobra de la puerta: 10 segundos a 100 MHz
);
 Port (
 --Entradas
    clk : in std_logic;
    reset : in std_logic;
    hab_puerta : in std_logic; -- Indica cuando se ha de activar el tiempo para cierre o apertura de la puerta
    hab_ascensor : in std_logic; --Indica cuando se ha de activar el tiempo de movimiento del ascensor
--Salidas
    temporizador_ascensor : out std_logic; --Indica que ha cumplido el tiempo de movimiento entre un piso y otro
    temporizador_puerta : out std_logic --Indica que el tiempo de cierre o apertura de la puerta se ha cumplido
  );
end Temporizador;

architecture Behavioral of Temporizador is

signal cnt_ascensor : natural range 0 to CICLOS_ASCENSOR :=0;
signal cnt_puerta : natural range 0 to CICLOS_PUERTA := 0;

begin
ascensor : process(clk,reset)
begin
   if reset = '1' then
      cnt_ascensor <= 0;
      temporizador_ascensor <= '0';
   elsif rising_edge(clk) then
      temporizador_ascensor <= '0';
      if hab_ascensor = '1' then
         if cnt_ascensor >= CICLOS_ASCENSOR - 1 then
            cnt_ascensor <= 0;
            temporizador_ascensor <= '1';
         else 
            cnt_ascensor <= cnt_ascensor + 1;
         end if;
      else cnt_ascensor <= 0;
      end if;
    end if;
end process ascensor;

puerta : process(clk,reset)
begin
   if reset = '1' then
      cnt_puerta <= 0;
      temporizador_puerta <= '0';
   elsif rising_edge(clk) then
      temporizador_puerta <= '0';
      if hab_puerta = '1' then
         if cnt_puerta >= CICLOS_PUERTA - 1 then
            cnt_puerta <= 0;
            temporizador_puerta <= '1';
         else 
            cnt_puerta <= cnt_puerta + 1;
         end if;
      else cnt_puerta <= 0;
      end if;
    end if;
end process puerta;

end Behavioral;
