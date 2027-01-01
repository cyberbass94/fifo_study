library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.NUMERIC_STD.all;
use IEEE.MATH_REAL.all;

-- A testbench has an EMPTY entity (no external pins — it creates its own clock/inputs).
entity tb_sync_fifo is
end tb_sync_fifo;

architecture sim of tb_sync_fifo is

  -- Parameters for the FIFO we are testing
  constant DATA_WIDTH : integer := 8;
  constant DEPTH      : integer := 8;
  constant COUNT_W    : integer := integer(ceil(log2(real(DEPTH)))) + 1;
  constant CLK_PERIOD : time    := 10 ns; -- 100 MHz clock

  -- Signals wired to the DUT (Design Under Test = sync_fifo)
  signal clk     : std_logic := '0';
  signal srst    : std_logic := '0';
  signal wr_en   : std_logic := '0';
  signal wr_data : std_logic_vector(DATA_WIDTH - 1 downto 0) := (others => '0');
  signal full    : std_logic;
  signal rd_en   : std_logic := '0';
  signal rd_data : std_logic_vector(DATA_WIDTH - 1 downto 0);
  signal empty   : std_logic;
  signal count   : std_logic_vector(COUNT_W - 1 downto 0);

  -- Set to true at the end of stim_proc so the clock stops cleanly in GHDL
  signal sim_done : boolean := false;

begin

  -- =========================================================================
  -- 1. Instantiate the DUT (wire testbench signals to sync_fifo ports)
  -- =========================================================================
  dut : entity work.sync_fifo
    generic map (
      DATA_WIDTH => DATA_WIDTH,
      DEPTH      => DEPTH
    )
    port map (
      clk     => clk,
      srst    => srst,
      wr_en   => wr_en,
      wr_data => wr_data,
      full    => full,
      rd_en   => rd_en,
      rd_data => rd_data,
      empty   => empty,
      count   => count
    );

  -- =========================================================================
  -- 2. Clock generator (flips clk every half-period until sim_done = true)
  -- =========================================================================
  clk_proc : process
  begin
    while not sim_done loop
      clk <= '0';
      wait for CLK_PERIOD / 2;
      clk <= '1';
      wait for CLK_PERIOD / 2;
    end loop;
    wait; -- stop forever
  end process;

  -- =========================================================================
  -- 3. Stimulus & self-checking assertions
  -- =========================================================================
  stim_proc : process

    -- Helper: wait for 1 rising edge, then wait 1 ns so outputs settle
    procedure tick is
    begin
      wait until rising_edge(clk);
      wait for 1 ns;
    end procedure;

    -- Tiny behavioral "golden queue" used in Test 5 (fill & drain)
    type queue_t is array (0 to DEPTH + 3) of std_logic_vector(DATA_WIDTH - 1 downto 0);
    variable exp_q    : queue_t := (others => (others => '0'));
    variable q_count  : integer := 0;
    variable q_rd_idx : integer := 0;

  begin

    -- -----------------------------------------------------------------------
    -- TEST 1: Synchronous reset
    -- -----------------------------------------------------------------------
    srst  <= '1';
    wr_en <= '0';
    rd_en <= '0';
    tick;
    tick;
    srst <= '0';
    tick;

    assert empty = '1'
      report "TEST 1 FAIL: expected empty='1' after reset" severity error;
    assert full = '0'
      report "TEST 1 FAIL: expected full='0' after reset" severity error;
    assert unsigned(count) = 0
      report "TEST 1 FAIL: expected count=0 after reset" severity error;
    report "TEST 1 PASS: reset state OK" severity note;

    -- -----------------------------------------------------------------------
    -- TEST 2: Write 3 words (A, B, C) & check FWFT (data ready BEFORE rd_en)
    -- -----------------------------------------------------------------------
    wr_en <= '1';
    wr_data <= x"A1"; tick; -- edge 1: A1 written to mem(0)
    wr_data <= x"B2"; tick; -- edge 2: B2 written to mem(1); A1 prefetched to ram_q
    wr_data <= x"C3"; tick; -- edge 3: C3 written to mem(2); A1 moves to s1_q; B2 to ram_q
    wr_en <= '0';

    assert empty = '0'
      report "TEST 2 FAIL: expected empty='0' after 3 writes" severity error;
    assert unsigned(count) = 3
      report "TEST 2 FAIL: expected count=3 after 3 writes" severity error;
    assert rd_data = x"A1"
      report "TEST 2 FAIL: FWFT head should already be x""A1"" before rd_en" severity error;
    report "TEST 2 PASS: FWFT wakeup & head word OK" severity note;

    -- -----------------------------------------------------------------------
    -- TEST 3: Stall (rd_en = '0') — output & count must NOT change
    -- -----------------------------------------------------------------------
    tick;
    tick;
    assert empty = '0' and rd_data = x"A1" and unsigned(count) = 3
      report "TEST 3 FAIL: stall changed rd_data/empty/count" severity error;
    report "TEST 3 PASS: stall hold OK" severity note;

    -- -----------------------------------------------------------------------
    -- TEST 4: Back-to-back FWFT read (zero bubbles: A1, B2, C3 on 3 clocks)
    -- -----------------------------------------------------------------------
    rd_en <= '1';
    assert rd_data = x"A1" report "TEST 4 FAIL: expected x""A1""" severity error;
    tick;
    assert empty = '0' and rd_data = x"B2" report "TEST 4 FAIL: expected x""B2""" severity error;
    tick;
    assert empty = '0' and rd_data = x"C3" report "TEST 4 FAIL: expected x""C3""" severity error;
    tick;
    rd_en <= '0';

    assert empty = '1' and unsigned(count) = 0
      report "TEST 4 FAIL: expected empty='1' and count=0 after drain" severity error;
    report "TEST 4 PASS: zero-bubble drain OK" severity note;

    -- -----------------------------------------------------------------------
    -- TEST 5: Read while empty must do nothing
    -- -----------------------------------------------------------------------
    rd_en <= '1';
    tick;
    rd_en <= '0';
    assert empty = '1' and unsigned(count) = 0
      report "TEST 5 FAIL: read-while-empty corrupted flags/count" severity error;
    report "TEST 5 PASS: read-while-empty guard OK" severity note;

    -- -----------------------------------------------------------------------
    -- TEST 6: Fill until full='1', verify extra write is ignored, then drain
    -- -----------------------------------------------------------------------
    q_count  := 0;
    q_rd_idx := 0;

    -- Write incrementing bytes until the FIFO asserts full='1'
    -- Note: 16#10# is VHDL based-literal syntax for hex 0x10 (decimal 16).
    --       General form: <base>#<value># (e.g., 16#FF# = 255, 2#1010# = 10).
    --       Adding q_count generates distinct bytes: 0x10, 0x11, 0x12, ...
    while full = '0' loop
      wr_en   <= '1';
      wr_data <= std_logic_vector(to_unsigned(16#10# + q_count, DATA_WIDTH));
      exp_q(q_count) := std_logic_vector(to_unsigned(16#10# + q_count, DATA_WIDTH));
      q_count := q_count + 1;
      tick;
    end loop;

    -- Try one extra write while full='1' (must be ignored!)
    wr_en   <= '1';
    wr_data <= x"FF";
    tick;
    wr_en <= '0';
    assert full = '1'
      report "TEST 6 FAIL: full should remain '1' after ignored write" severity error;
    assert to_integer(unsigned(count)) = q_count
      report "TEST 6 FAIL: count changed during write-while-full" severity error;

    -- Drain every word and compare against our reference queue
    rd_en <= '1';
    while q_rd_idx < q_count loop
      assert empty = '0'
        report "TEST 6 FAIL: FIFO went empty early" severity error;
      assert rd_data = exp_q(q_rd_idx)
        report "TEST 6 FAIL: data mismatch at word " & integer'image(q_rd_idx) severity error;
      q_rd_idx := q_rd_idx + 1;
      tick;
    end loop;
    rd_en <= '0';

    assert empty = '1' and unsigned(count) = 0
      report "TEST 6 FAIL: FIFO not empty after full drain" severity error;
    report "TEST 6 PASS: fill (" & integer'image(q_count) & " words), full-guard, & drain OK" severity note;

    -- -----------------------------------------------------------------------
    -- Done!
    -- -----------------------------------------------------------------------
    report "ALL TESTS COMPLETED" severity note;
    sim_done <= true;
    wait;
  end process;

end sim;
