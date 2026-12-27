--Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
--Copyright 2022-2025 Advanced Micro Devices, Inc. All Rights Reserved.
----------------------------------------------------------------------------------
--Tool Version: Vivado v.2025.2 (win64) Build 6299465 Fri Nov 14 19:35:11 GMT 2025
--Date        : Sat Dec 26 21:19:20 2026
--Host        : Supernova running 64-bit major release  (build 9200)
--Command     : generate_target design_1.bd
--Design      : design_1
--Purpose     : IP block netlist
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.all;
library UNISIM;
use UNISIM.VCOMPONENTS.all;
entity design_1 is
  port (
    pl_clk0    : out std_logic;
    pl_resetn0 : out std_logic_vector (0 to 0);
    probe0     : in std_logic_vector (3 downto 0)
  );
  attribute CORE_GENERATION_INFO             : string;
  attribute CORE_GENERATION_INFO of design_1 : entity is "design_1,IP_Integrator,{x_ipVendor=xilinx.com,x_ipLibrary=BlockDiagram,x_ipName=design_1,x_ipVersion=1.00.a,x_ipLanguage=VHDL,numBlks=6,numReposBlks=6,numNonXlnxBlks=0,numHierBlks=0,maxHierDepth=0,numSysgenBlks=0,numHlsBlks=0,numHdlrefBlks=0,numPkgbdBlks=0,bdsource=USER,da_zynq_ultra_ps_e_cnt=1,synth_mode=None}";
  attribute HW_HANDOFF                       : string;
  attribute HW_HANDOFF of design_1           : entity is "design_1.hwdef";
end design_1;

architecture STRUCTURE of design_1 is
  component design_1_zynq_ultra_ps_e_0_0 is
    port (
      pl_resetn0 : out std_logic;
      pl_clk0    : out std_logic
    );
  end component design_1_zynq_ultra_ps_e_0_0;
  component design_1_ila_0_0 is
    port (
      clk    : in std_logic;
      probe0 : in std_logic_vector (4 downto 0)
    );
  end component design_1_ila_0_0;
  component design_1_clk_wiz_0_0 is
    port (
      reset    : in std_logic;
      clk_in1  : in std_logic;
      clk_out1 : out std_logic;
      locked   : out std_logic
    );
  end component design_1_clk_wiz_0_0;
  component design_1_xlconcat_0_0 is
    port (
      In0  : in std_logic_vector (3 downto 0);
      In1  : in std_logic_vector (0 to 0);
      dout : out std_logic_vector (4 downto 0)
    );
  end component design_1_xlconcat_0_0;
  component design_1_proc_sys_reset_0_0 is
    port (
      slowest_sync_clk     : in std_logic;
      ext_reset_in         : in std_logic;
      aux_reset_in         : in std_logic;
      mb_debug_sys_rst     : in std_logic;
      dcm_locked           : in std_logic;
      mb_reset             : out std_logic;
      bus_struct_reset     : out std_logic_vector (0 to 0);
      peripheral_reset     : out std_logic_vector (0 to 0);
      interconnect_aresetn : out std_logic_vector (0 to 0);
      peripheral_aresetn   : out std_logic_vector (0 to 0)
    );
  end component design_1_proc_sys_reset_0_0;
  component design_1_xlconstant_0_0 is
    port (
      dout : out std_logic_vector (0 to 0)
    );
  end component design_1_xlconstant_0_0;
  signal GND_dout                                              : std_logic_vector (0 to 0);
  signal \^pl_clk0\                                            : std_logic;
  signal pl_clk_gen_locked                                     : std_logic;
  signal xlconcat_0_dout                                       : std_logic_vector (4 downto 0);
  signal zynq_ultra_ps_e_0_pl_clk0                             : std_logic;
  signal zynq_ultra_ps_e_0_pl_resetn0                          : std_logic;
  signal NLW_proc_sys_reset_0_mb_reset_UNCONNECTED             : std_logic;
  signal NLW_proc_sys_reset_0_bus_struct_reset_UNCONNECTED     : std_logic_vector (0 to 0);
  signal NLW_proc_sys_reset_0_interconnect_aresetn_UNCONNECTED : std_logic_vector (0 to 0);
  signal NLW_proc_sys_reset_0_peripheral_reset_UNCONNECTED     : std_logic_vector (0 to 0);
  attribute X_INTERFACE_INFO                                   : string;
  attribute X_INTERFACE_INFO of pl_clk0                        : signal is "xilinx.com:signal:clock:1.0 CLK.PL_CLK0 CLK";
  attribute X_INTERFACE_PARAMETER                              : string;
  attribute X_INTERFACE_PARAMETER of pl_clk0                   : signal is "XIL_INTERFACENAME CLK.PL_CLK0, CLK_DOMAIN design_1_clk_wiz_0_0_clk_out1, FREQ_HZ 99999000, FREQ_TOLERANCE_HZ 0, INSERT_VIP 0, PHASE 0.0";
  attribute X_INTERFACE_INFO of pl_resetn0                     : signal is "xilinx.com:signal:reset:1.0 RST.PL_RESETN0 RST";
  attribute X_INTERFACE_PARAMETER of pl_resetn0                : signal is "XIL_INTERFACENAME RST.PL_RESETN0, INSERT_VIP 0, POLARITY ACTIVE_LOW";
begin
  pl_clk0 <= \^pl_clk0\;
  GND : component design_1_xlconstant_0_0
    port map
    (
      dout(0) => GND_dout(0)
    );
    ila_0 : component design_1_ila_0_0
      port map
      (
        clk                => \^pl_clk0\,
        probe0(4 downto 0) => xlconcat_0_dout(4 downto 0)
      );
      pl_clk_gen : component design_1_clk_wiz_0_0
        port map
        (
          clk_in1  => zynq_ultra_ps_e_0_pl_clk0,
          clk_out1 => \^pl_clk0\,
          locked   => pl_clk_gen_locked,
          reset    => GND_dout(0)
        );
        proc_sys_reset_0 : component design_1_proc_sys_reset_0_0
          port map
          (
            aux_reset_in            => '1',
            bus_struct_reset(0)     => NLW_proc_sys_reset_0_bus_struct_reset_UNCONNECTED(0),
            dcm_locked              => '1',
            ext_reset_in            => zynq_ultra_ps_e_0_pl_resetn0,
            interconnect_aresetn(0) => NLW_proc_sys_reset_0_interconnect_aresetn_UNCONNECTED(0),
            mb_debug_sys_rst        => '0',
            mb_reset                => NLW_proc_sys_reset_0_mb_reset_UNCONNECTED,
            peripheral_aresetn(0)   => pl_resetn0(0),
            peripheral_reset(0)     => NLW_proc_sys_reset_0_peripheral_reset_UNCONNECTED(0),
            slowest_sync_clk        => \^pl_clk0\
          );
          xlconcat_0 : component design_1_xlconcat_0_0
            port map
            (
              In0(3 downto 0)  => probe0(3 downto 0),
              In1(0)           => pl_clk_gen_locked,
              dout(4 downto 0) => xlconcat_0_dout(4 downto 0)
            );
            zynq_ultra_ps_e_0 : component design_1_zynq_ultra_ps_e_0_0
              port map
              (
                pl_clk0    => zynq_ultra_ps_e_0_pl_clk0,
                pl_resetn0 => zynq_ultra_ps_e_0_pl_resetn0
              );
            end STRUCTURE;
