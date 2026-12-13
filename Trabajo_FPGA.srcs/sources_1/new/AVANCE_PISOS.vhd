----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 13.12.2026 18:21:06
-- Design Name: 
-- Module Name: AVANCE_PISOS - Behavioral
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

--Bloque que sirve para controlar el avance entre pisos una vez llamado el ascensor

entity AVANCE_PISOS is
  Port ( 
      --Entradas
      clk : in std_logic;
      temporizador_ascensor : in std_logic;
      reset : in std_logic;
      motor : in std_logic_vector (1 downto 0);
      
      --Salidas
      piso_actual : out std_logic_vector (1 downto 0)
  );
end AVANCE_PISOS;

architecture Behavioral of AVANCE_PISOS is

signal piso : unsigned (1 downto 0):= "00";

begin

piso_actual <= std_logic_vector (piso);

movimiento_ascensor : process(clk, reset)
begin
     if reset = '1' then
        piso <= "00";
     elsif rising_edge(clk) then
        if temporizador_ascensor = '1' then
           if motor = "01" then -- Motor sube el ascensor
              piso <= piso + 1; 
           elsif motor = "10" then 
              piso <= piso - 1;
           end if; 
        end if;
      end if;
end process movimiento_ascensor;

end Behavioral;
