--Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
--Copyright 2022-2025 Advanced Micro Devices, Inc. All Rights Reserved.
----------------------------------------------------------------------------------
--Tool Version: Vivado v.2025.2 (win64) Build 6299465 Fri Nov 14 19:35:11 GMT 2025
--Date        : Sun Dec  6 21:31:07 2026
--Host        : Supernova running 64-bit major release  (build 9200)
--Command     : generate_target design_1_wrapper.bd
--Design      : design_1_wrapper
--Purpose     : IP block netlist
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.all;
library UNISIM;
use UNISIM.VCOMPONENTS.all;

entity design_1_wrapper is
  port (
    leds : out std_logic_vector (1 downto 0)
  );
end design_1_wrapper;

architecture STRUCTURE of design_1_wrapper is
  signal probe_signal : std_logic_vector(3 downto 0);
  signal clk_signal   : std_logic;
  signal rstn_signal  : std_logic_vector(0 downto 0);

  component design_1 is
    port (
      probe0     : in std_logic_vector (3 downto 0);
      pl_clk0    : out std_logic;
      pl_resetn0 : out std_logic_vector (0 to 0)
    );
  end component design_1;

  component phase_0 is
    port (
      clk      : in std_logic;
      leds     : out std_logic_vector (1 downto 0);
      pmod_out : out std_logic_vector (3 downto 0);
      resetn   : in std_logic);
  end component;
begin
  design_1_i : component design_1
    port map
    (
      pl_clk0    => clk_signal,
      pl_resetn0 => rstn_signal,
      probe0     => probe_signal
    );

    phase_0_inst : phase_0
    port map
    (
      clk      => clk_signal,
      leds     => leds,
      pmod_out => probe_signal,
      resetn   => rstn_signal(0)
    );
  end STRUCTURE;
