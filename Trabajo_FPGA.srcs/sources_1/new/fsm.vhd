----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 06.12.2026 20:16:46
-- Design Name: 
-- Module Name: fsm - Behavioral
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

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity fsm is
   Port ( 
   CLK : in std_logic;  --Señal de Reloj para sincronización
   reset : in std_logic; 
   llamada_piso : std_logic;  --Señal de llamada válida del ascensor
   piso_solicitado : in std_logic_vector(1 downto 0); --Piso que ha realizado la lllamada al ascensor
   piso_actual : in std_logic_vector(1 downto 0); --Piso en el que se cuentra el ascensor
   motor : out std_logic_vector(1 downto 0); --Motor del ascensor 00 parado 01 subiendo 10 bajando
   puerta : out std_logic --Puerta ascensor 1 abierta 0 cerrada
      );
end fsm;

architecture Behavioral of fsm is

  type ESTADOS is (REPOSO, CERRANDO_PUERTAS, MOVIENDOSE,ABRIENDO_PUERTAS);
  signal estado_actual: ESTADOS := REPOSO;
  signal siguiente_estado: ESTADOS;
  signal piso_siguiente : unsigned (1 downto 0); --Misma información que piso_registro, une la actualización en lógica_fsm y en registro_fsm
  signal piso_registro : unsigned (1 downto 0); --Valor registrado del psio al que se quiere ir para evitar la perdida de infromación
begin
 
 registro_fsm: process(clk, reset) --Proceso de Registro de Estado y Piso Objetivo
 begin
   if reset = '1' then 
     estado_actual <= REPOSO;
     piso_registro <= (others => '0');
   elsif rising_edge(clk) then
     estado_actual <= siguiente_estado;
     piso_registro <= piso_siguiente;
   end if;
 end process registro_fsm;
 
logica_fsm:  process(llamada_piso, estado_actual, piso_solicitado, piso_actual, piso_registro)
begin
  siguiente_estado <= estado_actual;
  piso_siguiente <= piso_registro;
  
  case estado_actual is 
       when REPOSO =>
           motor <= "00";
           puerta <='1';
           if(llamada_piso = '1') and (unsigned(piso_solicitado)/= unsigned(piso_actual)) then
             piso_siguiente <= unsigned(piso_solicitado);
             siguiente_estado <= CERRANDO_PUERTAS;
           end if;
       when CERRANDO_PUERTAS =>
           puerta <= '0';
           siguiente_estado <= MOVIENDOSE;
           
       when MOVIENDOSE =>
           puerta <= '0';
           if unsigned(piso_actual) < piso_registro then
             motor <= "01";
             siguiente_estado <= MOVIENDOSE;
           elsif unsigned(piso_actual) > piso_registro then
             motor <= "10";
             siguiente_estado <= MOVIENDOSE;
           else
             motor <= "00";
             siguiente_estado <= ABRIENDO_PUERTAS;
           end if;
        when ABRIENDO_PUERTAS =>
            puerta <= '1';
            motor <= "00";
            siguiente_estado <= REPOSO;
        end case;
        
end process logica_fsm;

end Behavioral;
