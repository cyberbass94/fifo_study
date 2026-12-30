----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/06/2026 07:44:18 PM
-- Design Name: 
-- Module Name: sync_fifo - Behavioral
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
use IEEE.NUMERIC_STD.all;
use IEEE.MATH_REAL.all;

entity sync_fifo is
  generic (
    DATA_WIDTH : integer := 8; -- Width of the data bus
    DEPTH      : integer := 8  -- Depth of the FIFO (must be power of 2)
  );
  port (
    clk     : in std_logic;
    srst    : in std_logic;
    wr_en   : in std_logic;
    wr_data : in std_logic_vector (DATA_WIDTH - 1 downto 0);
    full    : out std_logic;
    rd_en   : in std_logic;
    rd_data : out std_logic_vector (DATA_WIDTH - 1 downto 0);
    empty   : out std_logic;
    count   : out std_logic_vector (integer(ceil(log2(real(DEPTH)))) downto 0)
  );
end sync_fifo;

architecture Behavioral of sync_fifo is

  constant ADDR_BITS : integer := integer(ceil(log2(real(DEPTH))));

  type mem_t is array (0 to DEPTH - 1) of std_logic_vector(DATA_WIDTH - 1 downto 0);
  signal mem : mem_t;

  signal wr_ptr, rd_ptr : unsigned(ADDR_BITS downto 0); -- ADDR_BITS + 1 to distinguish full vs empty
  signal wr_addr, rd_addr : unsigned(ADDR_BITS - 1 downto 0);

  signal rd_data_reg : std_logic_vector(DATA_WIDTH - 1 downto 0);
  signal empty_reg   : std_logic;
  signal full_reg    : std_logic;

begin

  -- Address slices (lower ADDR_BITS only)
  wr_addr <= wr_ptr(ADDR_BITS - 1 downto 0);
  rd_addr <= rd_ptr(ADDR_BITS - 1 downto 0);

  -- Full/Empty detection
  empty_reg <= '1' when (wr_ptr = rd_ptr) else '0';
  full_reg  <= '1' when (wr_ptr /= rd_ptr) and (wr_addr = rd_addr) else '0';

  -- Output port wiring (update empty / rd_data when you wire FWFT)
  full    <= full_reg;
  empty   <= empty_reg;
  rd_data <= rd_data_reg;
  count   <= std_logic_vector(wr_ptr - rd_ptr);

  process_read: process(clk) begin
    if rising_edge(clk) then
      if srst = '1' then
        rd_ptr <= (others => '0');
      else
        if (rd_en = '1' and empty_reg = '0') then
          rd_ptr      <= rd_ptr + 1;
          rd_data_reg <= mem(to_integer(rd_addr));
        end if;
      end if;
    end if;
  end process;

  process_write: process(clk) begin
    if rising_edge(clk) then
      if srst = '1' then
        wr_ptr <= (others => '0');
      else
        if (wr_en = '1' and full_reg = '0') then
          wr_ptr <= wr_ptr + 1;
          mem(to_integer(wr_addr)) <= wr_data;
        end if;
      end if;
    end if;
  end process;

  process_fwft_out: process(clk) begin
    if rising_edge(clk) then
      if srst = '1' then

      else
        
      end if;
    end if;
  end process;


end Behavioral;