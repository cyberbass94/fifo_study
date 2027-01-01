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

  -- Data path registers (kept OUTSIDE srst so Vivado infers BRAM for mem/ram_q)
  signal ram_q, s1_q : std_logic_vector(DATA_WIDTH - 1 downto 0); -- ram_q = Stage 1 BRAM output; s1_q = Stage 2 output FF (-> rd_data)
  signal empty_ram   : std_logic;                                 -- '1' when mem array itself is empty (wr_ptr = rd_ptr)
  signal full_ram    : std_logic;                                 -- '1' when mem array itself is full (MSBs differ, lower bits match)

  -- 2-stage FWFT pipeline signals
  signal ram_valid : std_logic;                                      -- '1' when ram_q (Stage 1) holds an unread word
  signal out_data  : std_logic_vector(DATA_WIDTH - 1 downto 0);      -- Unused (Stage 2 currently uses s1_q above)
  signal out_valid : std_logic;                                      -- '1' when s1_q (Stage 2) holds an unread word (empty <= not out_valid)
  signal ram_rd_en : std_logic;                                      -- Read-enable for mem (BRAM -> Stage 1 ram_q)
  signal s1_rd_en  : std_logic;                                      -- Read-enable for Stage 1 (ram_q -> Stage 2 s1_q)

begin

  -- Address slices (lower ADDR_BITS only)
  wr_addr <= wr_ptr(ADDR_BITS - 1 downto 0);
  rd_addr <= rd_ptr(ADDR_BITS - 1 downto 0);

  -- Full/Empty detection (BRAM array level)
  empty_ram <= '1' when (wr_ptr = rd_ptr) else '0';
  full_ram  <= '1' when (wr_ptr /= rd_ptr) and (wr_addr = rd_addr) else '0';

  -- Output port wiring
  -- Note: empty stays '1' until a word reaches Stage 2 (s1_q), which takes 2 cycles from empty.
  full    <= full_ram;
  empty   <= not out_valid;
  rd_data <= s1_q;

  -- 2-stage FWFT enable chain (same 1-FF prefetch rule chained twice):
  --   s1_rd_en  = rd_en for Stage 1 (move ram_q -> s1_q when Stage 1 valid and Stage 2 empty or popping)
  --   ram_rd_en = rd_en for mem     (move mem   -> ram_q when mem non-empty and Stage 1 empty or draining)
  ram_rd_en <= (not empty_ram) and ((not ram_valid) or s1_rd_en);
  s1_rd_en  <= ram_valid and ((not out_valid) or rd_en);

  -- Total unread words across all 3 slots: mem (wr_ptr - rd_ptr) + Stage 1 (ram_valid) + Stage 2 (out_valid)
  process_count:process(wr_ptr, rd_ptr, ram_valid, out_valid)
    variable total : unsigned(ADDR_BITS downto 0);
  begin
    total := wr_ptr - rd_ptr;
    if ram_valid = '1' then
      total := total + 1;
    end if;
    if out_valid = '1' then
      total := total + 1;
    end if;
    count <= std_logic_vector(total);
  end process;

  -- Synchronous read & Stage 1 -> Stage 2 shift (ram_q / s1_q intentionally not reset for BRAM inference)
  process_read: process(clk) begin
    if rising_edge(clk) then
      if srst = '1' then
        rd_ptr <= (others => '0');
      else
        if (ram_rd_en = '1') then
          rd_ptr <= rd_ptr + 1;                 -- advance mem read pointer as soon as word leaves mem
          ram_q  <= mem(to_integer(rd_addr));   -- Stage 1: BRAM registered read
        end if;

        if (s1_rd_en = '1') then
          s1_q <= ram_q;                        -- Stage 2: fabric FF copy from Stage 1
        end if;
      end if;
    end if;
  end process;

  -- Synchronous write into BRAM array (no reset on mem for clean BRAM inference)
  process_write: process(clk) begin
    if rising_edge(clk) then
      if srst = '1' then
        wr_ptr <= (others => '0');
      else
        if (wr_en = '1' and full_ram = '0') then
          wr_ptr <= wr_ptr + 1;
          mem(to_integer(wr_addr)) <= wr_data;
        end if;
      end if;
    end if;
  end process;

  -- Valid-bit tracking for Stage 1 (ram_valid) and Stage 2 (out_valid):
  --   Set to '1' when a new word enters (even if one leaves simultaneously — 'if' has priority).
  --   Clear to '0' only when a word leaves with no refill. Otherwise hold current value.
  process_fwft_out: process(clk) begin
    if rising_edge(clk) then
      if srst = '1' then
        ram_valid <= '0';
        out_valid <= '0';
      else
        -- Stage 1 valid (ram_q)
        if (ram_rd_en = '1') then
          ram_valid <= '1';
        elsif (ram_rd_en = '0' and s1_rd_en = '1') then
          ram_valid <= '0';
        else
          ram_valid <= ram_valid;
        end if;

        -- Stage 2 valid (s1_q -> drives 'not empty')
        if (s1_rd_en = '1') then
          out_valid <= '1';
        elsif (s1_rd_en = '0' and rd_en = '1') then
          out_valid <= '0';
        else
          out_valid <= out_valid;
        end if;
      end if;
    end if;
  end process;


end Behavioral;