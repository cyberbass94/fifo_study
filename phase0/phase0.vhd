----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/06/2026 07:44:18 PM
-- Design Name: 
-- Module Name: phase_0 - Behavioral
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
use IEEE.STD_LOGIC_1164.all;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
use IEEE.NUMERIC_STD.all;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity phase_0 is
  port (
    clk      : in std_logic;
    leds     : out std_logic_vector (1 downto 0);
    pmod_out : out std_logic_vector (3 downto 0);
    resetn   : in std_logic);
end phase_0;

architecture Behavioral of phase_0 is
  signal resetn_sync1, resetn_sync2 : std_logic                      := '0';
  constant clk_div_2Hz              : std_logic_vector (27 downto 0) := x"17D783F"; -- 32-bit clock divider constant
  signal clk_div_counter1           : std_logic_vector (27 downto 0) := (others => '0'); -- 32-bit clock divider counter
  signal clk_div_counter2           : std_logic_vector (1 downto 0)  := (others => '0'); -- 32-bit clock divider counter
  signal clk_div_counter_pmod       : std_logic_vector (7 downto 0)  := (others => '0'); -- 32-bit clock divider counter
  signal led1_signal                : std_logic                      := '0';
begin
  -- Synchronize the reset signal to the clock domain
  sync : process (clk)
  begin
    if rising_edge(clk) then
      resetn_sync1 <= resetn;
      resetn_sync2 <= resetn_sync1;
    end if;
  end process;

  leds     <= clk_div_counter2(1) & led1_signal; -- Connect the second counter to the LEDs
  pmod_out <= clk_div_counter_pmod(7 downto 4); -- Connect the PMOD output to the UPPER 4 bits of the counter
  -- Connect the PMOD output to the LOWER 4 bits of the counter
  clk_div : process (clk, resetn_sync2)
  begin
    if rising_edge(clk) then
      if resetn_sync2 = '0' then
        clk_div_counter1     <= (others => '0');
        clk_div_counter2     <= (others => '0');
        clk_div_counter_pmod <= (others => '0');
        led1_signal          <= '0';
      else
        -- Increment the clock divider counter
        clk_div_counter_pmod <= std_logic_vector(unsigned(clk_div_counter_pmod) + 1);

        -- Check if the counter has reached the desired value for 4Hz
        if (clk_div_counter1 = clk_div_2Hz) then
          clk_div_counter2 <= std_logic_vector(unsigned(clk_div_counter2) + 1); -- Increment the second counter
          clk_div_counter1 <= (others => '0'); -- Reset the counter
          led1_signal      <= not led1_signal;
        else
          led1_signal      <= led1_signal; -- Maintain the current state of the LED
          clk_div_counter2 <= clk_div_counter2; -- Maintain the current state of the second counter
          clk_div_counter1 <= std_logic_vector(unsigned(clk_div_counter1) + 1);
        end if;
      end if;
    end if;
  end process;

end Behavioral;
