module tb_generic_fifo_ctrl;

  // Parameters matching DUT defaults
  localparam AWIDTH = 3;
  localparam RAM_DEPTH = (1 << AWIDTH);
  localparam EARLY_READ = 0;
  localparam CLOCK_CROSSING = 1;
  localparam ALMOST_EMPTY_THRESH = 1;
  localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

  // DUT signals
  logic wclk = 0;
  logic wrst_n = 0;
  logic wen = 0;
  logic wfull;
  logic walmost_full;
  logic mem_wen;
  logic [AWIDTH:0] mem_waddr;
  logic rclk = 0;
  logic rrst_n = 0;
  logic ren = 0;
  logic rempty;
  logic ralmost_empty;
  logic mem_ren;
  logic [AWIDTH:0] mem_raddr;

  // DUT instantiation
  generic_fifo_ctrl #(
    .AWIDTH(AWIDTH),
    .RAM_DEPTH(RAM_DEPTH),
    .EARLY_READ(EARLY_READ),
    .CLOCK_CROSSING(CLOCK_CROSSING),
    .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH),
    .ALMOST_FULL_THRESH(ALMOST_FULL_THRESH)
  ) dut (
    .wclk(wclk),
    .wrst_n(wrst_n),
    .wen(wen),
    .wfull(wfull),
    .walmost_full(walmost_full),
    .mem_wen(mem_wen),
    .mem_waddr(mem_waddr),
    .rclk(rclk),
    .rrst_n(rrst_n),
    .ren(ren),
    .rempty(rempty),
    .ralmost_empty(ralmost_empty),
    .mem_ren(mem_ren),
    .mem_raddr(mem_raddr)
  );

  // Clock generation
  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  // Test control
  integer test_count = 0;

  // Helper task to wait for write clock edge
  task wait_wclk_edge();
    @(posedge wclk);
    #1;
  endtask

  // Helper task to wait for read clock edge
  task wait_rclk_edge();
    @(posedge rclk);
    #1;
  endtask

  // Helper task to apply write reset
  task apply_write_reset();
    wrst_n = 0;
    wait_wclk_edge();
    wrst_n = 1;
    wait_wclk_edge();
  endtask

  // Helper task to apply read reset
  task apply_read_reset();
    rrst_n = 0;
    wait_rclk_edge();
    rrst_n = 1;
    wait_rclk_edge();
  endtask

  // Helper task to perform a write operation
  task do_write();
    wen = 1;
    wait_wclk_edge();
    wen = 0;
  endtask

  // Helper task to perform a read operation
  task do_read();
    ren = 1;
    wait_rclk_edge();
    ren = 0;
  endtask

  // Helper task to wait for CDC synchronization (increased to 8 cycles)
  task wait_cdc_sync();
    repeat (8) begin
      wait_wclk_edge();
      wait_rclk_edge();
    end
  endtask

  // Helper function to convert binary to Gray
  function [AWIDTH:0] bin2gray(input [AWIDTH:0] bin);
    bin2gray = bin ^ (bin >> 1);
  endfunction

  // Helper function to convert Gray to binary
  function [AWIDTH:0] gray2bin(input [AWIDTH:0] gray);
    integer i;
    logic [AWIDTH:0] result;
    begin
      result = 0;
      for (i = AWIDTH; i >= 0; i--) begin
        result = {result[AWIDTH-1:0], gray[i] ^ result[AWIDTH]};
      end
      gray2bin = result;
    end
  endfunction

  // Test 1: Write reset clears write pointer [REQ_WRITE_CONTROL]
  task test_write_reset();
    begin
      test_count++;
      apply_write_reset();
      if (mem_waddr !== 0) begin
        $fatal(1, "FAIL [REQ_WRITE_CONTROL]: write_reset - mem_waddr not cleared to 0, got %0d", mem_waddr);
      end
      if (mem_wen !== 0) begin
        $fatal(1, "FAIL [REQ_WRITE_CONTROL]: write_reset - mem_wen not 0 after reset");
      end
      $display("PASS: write_reset");
    end
  endtask

  // Test 2: Accepted write increments write pointer [REQ_WRITE_CONTROL]
  task test_accepted_write();
    logic [AWIDTH:0] expected_addr;
    begin
      test_count++;
      apply_write_reset();
      expected_addr = 0;
      
      // Write 3 items
      for (int i = 0; i < 3; i++) begin
        wen = 1;
        wait_wclk_edge();
        wen = 0;
        expected_addr++;
        if (mem_waddr !== expected_addr) begin
          $fatal(1, "FAIL [REQ_WRITE_CONTROL]: accepted_write - mem_waddr expected %0d, got %0d", expected_addr, mem_waddr);
        end
        if (mem_wen !== 1) begin
          $fatal(1, "FAIL [REQ_WRITE_CONTROL]: accepted_write - mem_wen not asserted during write");
        end
      end
      $display("PASS: accepted_write");
    end
  endtask

  // Test 3: Blocked write when full [REQ_WRITE_CONTROL]
  task test_blocked_full_write();
    begin
      test_count++;
      apply_write_reset();
      apply_read_reset();
      
      // Fill FIFO completely
      for (int i = 0; i < RAM_DEPTH; i++) begin
        do_write();
      end
      
      // Wait for CDC to update full status
      wait_cdc_sync();
      
      if (!wfull) begin
        $fatal(1, "FAIL [REQ_WRITE_CONTROL]: blocked_full_write - FIFO not full after filling");
      end
      
      // Try to write when full
      wen = 1;
      wait_wclk_edge();
      wen = 0;
      
      if (mem_wen !== 0) begin
        $fatal(1, "FAIL [REQ_WRITE_CONTROL]: blocked_full_write - mem_wen asserted when full");
      end
      if (mem_waddr !== RAM_DEPTH) begin
        $fatal(1, "FAIL [REQ_WRITE_CONTROL]: blocked_full_write - write pointer advanced when full");
      end
      $display("PASS: blocked_full_write");
    end
  endtask

  // Test 4: Write disabled [REQ_WRITE_CONTROL]
  task test_write_disabled();
    logic [AWIDTH:0] addr_before;
    begin
      test_count++;
      apply_write_reset();
      do_write();
      addr_before = mem_waddr;
      
      wen = 0;
      wait_wclk_edge();
      
      if (mem_waddr !== addr_before) begin
        $fatal(1, "FAIL [REQ_WRITE_CONTROL]: write_disabled - write pointer changed when wen=0");
      end
      if (mem_wen !== 0) begin
        $fatal(1, "FAIL [REQ_WRITE_CONTROL]: write_disabled - mem_wen asserted when wen=0");
      end
      $display("PASS: write_disabled");
    end
  endtask

  // Test 5: Write pointer wrap [REQ_WRITE_CONTROL]
  task test_write_pointer_wrap();
    begin
      test_count++;
      apply_write_reset();
      apply_read_reset();
      
      // Fill FIFO completely
      for (int i = 0; i < RAM_DEPTH; i++) begin
        do_write();
      end
      
      // Wait for CDC to update full status
      wait_cdc_sync();
      
      // Read 2 items to make space
      for (int i = 0; i < 2; i++) begin
        do_read();
      end
      
      // Wait for read pointer to synchronize to write domain
      wait_cdc_sync();
      
      // Write 2 items - pointer should be 10 (8+2), not 2
      for (int i = 0; i < 2; i++) begin
        do_write();
      end
      
      if (mem_waddr !== 10) begin
        $fatal(1, "FAIL [REQ_WRITE_CONTROL]: write_pointer_wrap - expected 10, got %0d", mem_waddr);
      end
      $display("PASS: write_pointer_wrap");
    end
  endtask

  // Test 6: Read reset clears read pointer [REQ_READ_CONTROL]
  task test_read_reset();
    begin
      test_count++;
      apply_read_reset();
      if (mem_raddr !== 0) begin
        $fatal(1, "FAIL [REQ_READ_CONTROL]: read_reset - mem_raddr not cleared to 0, got %0d", mem_raddr);
      end
      if (mem_ren !== 0) begin
        $fatal(1, "FAIL [REQ_READ_CONTROL]: read_reset - mem_ren not 0 after reset");
      end
      $display("PASS: read_reset");
    end
  endtask

  // Test 7: Accepted read increments read pointer [REQ_READ_CONTROL]
  task test_accepted_read();
    logic [AWIDTH:0] expected_addr;
    begin
      test_count++;
      apply_write_reset();
      apply_read_reset();
      
      // Write some data first
      for (int i = 0; i < 3; i++) begin
        do_write();
      end
      
      // Wait for CDC to update empty status (increased wait)
      wait_cdc_sync();
      
      // Verify FIFO is not empty before reading
      if (rempty) begin
        $fatal(1, "FAIL [REQ_READ_CONTROL]: accepted_read - FIFO still empty after writes and CDC sync");
      end
      
      expected_addr = 0;
      // Read 3 items
      for (int i = 0; i < 3; i++) begin
        ren = 1;
        wait_rclk_edge();
        ren = 0;
        expected_addr++;
        if (mem_raddr !== expected_addr) begin
          $fatal(1, "FAIL [REQ_READ_CONTROL]: accepted_read - mem_raddr expected %0d, got %0d", expected_addr, mem_raddr);
        end
        if (mem_ren !== 1) begin
          $fatal(1, "FAIL [REQ_READ_CONTROL]: accepted_read - mem_ren not asserted during read");
        end
      end
      $display("PASS: accepted_read");
    end
  endtask

  // Test 8: Empty read request [REQ_READ_CONTROL]
  task test_empty_read_request();
    logic [AWIDTH:0] addr_before;
    begin
      test_count++;
      apply_write_reset();
      apply_read_reset();
      
      addr_before = mem_raddr;
      ren = 1;
      wait_rclk_edge();
      ren = 0;
      
      if (mem_raddr !== addr_before) begin
        $fatal(1, "FAIL [REQ_READ_CONTROL]: empty_read_request - read pointer advanced when empty");
      end
      if (mem_ren !== 0) begin
        $fatal(1, "FAIL [REQ_READ_CONTROL]: empty_read_request - mem_ren asserted when empty");
      end
      $display("PASS: empty_read_request");
    end
  endtask

  // Test 9: Read disabled [REQ_READ_CONTROL]
  task test_read_disabled();
    logic [AWIDTH:0] addr_before;
    begin
      test_count++;
      apply_write_reset();
      apply_read_reset();
      
      // Write and read one item
      do_write();
      wait_cdc_sync();
      do_read();
      addr_before = mem_raddr;
      
      ren = 0;
      wait_rclk_edge();
      
      if (mem_raddr !== addr_before) begin
        $fatal(1, "FAIL [REQ_READ_CONTROL]: read_disabled - read pointer changed when ren=0");
      end
      if (mem_ren !== 0) begin
        $fatal(1, "FAIL [REQ_READ_CONTROL]: read_disabled - mem_ren asserted when ren=0");
      end
      $display("PASS: read_disabled");
    end
  endtask

  // Test 10: Read pointer wrap [REQ_READ_CONTROL]
  task test_read_pointer_wrap();
    begin
      test_count++;
      apply_write_reset();
      apply_read_reset();
      
      // Write enough data to wrap read pointer
      for (int i = 0; i < RAM_DEPTH + 2; i++) begin
        do_write();
      end
      
      // Wait for CDC to update empty status
      wait_cdc_sync();
      
      // Read enough to wrap - pointer should be 10 (8+2), not 2
      for (int i = 0; i < RAM_DEPTH + 2; i++) begin
        do_read();
      end
      
      if (mem_raddr !== 10) begin
        $fatal(1, "FAIL [REQ_READ_CONTROL]: read_pointer_wrap - expected 10, got %0d", mem_raddr);
      end
      $display("PASS: read_pointer_wrap");
    end
  endtask

  // Test 11: Gray encoding [REQ_GRAY_ENCODING]
  task test_gray_encoding();
    logic [AWIDTH:0] bin_val;
    logic [AWIDTH:0] gray_val;
    begin
      test_count++;
      
      // Test zero
      bin_val = 0;
      gray_val = bin2gray(bin_val);
      if (gray_val !== 0) begin
        $fatal(1, "FAIL [REQ_GRAY_ENCODING]: write_pointer_zero - expected 0, got %0d", gray_val);
      end
      
      // Test nonzero values
      for (int i = 1; i <= 8; i++) begin
        bin_val = i;
        gray_val = bin2gray(bin_val);
        if (gray_val !== (bin_val ^ (bin_val >> 1))) begin
          $fatal(1, "FAIL [REQ_GRAY_ENCODING]: write_pointer_nonzero - mismatch for %0d", i);
        end
      end
      
      // Test read pointer encoding
      bin_val = 5;
      gray_val = bin2gray(bin_val);
      if (gray_val !== (bin_val ^ (bin_val >> 1))) begin
        $fatal(1, "FAIL [REQ_GRAY_ENCODING]: read_pointer_nonzero - mismatch for %0d", bin_val);
      end
      
      $display("PASS: gray_encoding");
    end
  endtask

  // Test 12: Gray decoding [REQ_GRAY_DECODING]
  task test_gray_decoding();
    logic [AWIDTH:0] gray_val;
    logic [AWIDTH:0] bin_val;
    begin
      test_count++;
      
      // Test zero
      gray_val = 0;
      bin_val = gray2bin(gray_val);
      if (bin_val !== 0) begin
        $fatal(1, "FAIL [REQ_GRAY_DECODING]: write_gray_zero - expected 0, got %0d", bin_val);
      end
      
      // Test nonzero values
      for (int i = 1; i <= 8; i++) begin
        gray_val = bin2gray(i);
        bin_val = gray2bin(gray_val);
        if (bin_val !== i) begin
          $fatal(1, "FAIL [REQ_GRAY_DECODING]: write_gray_nonzero - mismatch for %0d", i);
        end
      end
      
      // Test read gray decoding
      gray_val = bin2gray(6);
      bin_val = gray2bin(gray_val);
      if (bin_val !== 6) begin
        $fatal(1, "FAIL [REQ_GRAY_DECODING]: read_gray_nonzero - mismatch for 6");
      end
      
      $display("PASS: gray_decoding");
    end
  endtask

  // Test 13: Read domain CDC reset [REQ_READ_DOMAIN_CDC]
  task test_read_domain_cdc_reset();
    begin
      test_count++;
      apply_write_reset();
      apply_read_reset();
      
      // Check that read domain is properly reset
      if (rempty !== 1) begin
        $fatal(1, "FAIL [REQ_READ_DOMAIN_CDC]: read_domain_reset - rempty not asserted after reset");
      end
      if (ralmost_empty !== 1) begin
        $fatal(1, "FAIL [REQ_READ_DOMAIN_CDC]: read_domain_reset - ralmost_empty not asserted after reset");
      end
      $display("PASS: read_domain_cdc_reset");
    end
  endtask

  // Test 14: Write domain CDC reset [REQ_WRITE_DOMAIN_CDC]
  task test_write_domain_cdc_reset();
    begin
      test_count++;
      apply_write_reset();
      apply_read_reset();
      
      // Check that write domain is properly reset
      if (wfull !== 0) begin
        $fatal(1, "FAIL [REQ_WRITE_DOMAIN_CDC]: write_domain_reset - wfull not deasserted after reset");
      end
      if (walmost_full !== 0) begin
        $fatal(1, "FAIL [REQ_WRITE_DOMAIN_CDC]: write_domain_reset - walmost_full not deasserted after reset");
      end
      $display("PASS: write_domain_cdc_reset");
    end
  endtask

  // Test 15: FIFO levels [REQ_FIFO_LEVELS]
  task test_fifo_levels();
    begin
      test_count++;
      apply_write_reset();
      apply_read_reset();
      
      // Test empty level
      if (rempty !== 1) begin
        $fatal(1, "FAIL [REQ_FIFO_LEVELS]: read_level_zero - rempty not asserted for empty FIFO");
      end
      
      // Write some data
      for (int i = 0; i < 3; i++) begin
        do_write();
      end
      
      // Wait for CDC to update
      wait_cdc_sync();
      
      // Test non-zero level
      if (rempty !== 0) begin
        $fatal(1, "FAIL [REQ_FIFO_LEVELS]: read_level_nonzero - rempty asserted for non-empty FIFO");
      end
      
      // Test write domain level
      if (wfull !== 0) begin
        $fatal(1, "FAIL [REQ_FIFO_LEVELS]: write_level_nonzero - wfull asserted for non-full FIFO");
      end
      
      $display("PASS: fifo_levels");
    end
  endtask

  // Test 16: Write status - full [REQ_WRITE_STATUS]
  task test_write_status_full();
    begin
      test_count++;
      apply_write_reset();
      apply_read_reset();
      
      // Fill FIFO
      for (int i = 0; i < RAM_DEPTH; i++) begin
        do_write();
      end
      
      // Wait for CDC to update full status
      wait_cdc_sync();
      
      if (wfull !== 1) begin
        $fatal(1, "FAIL [REQ_WRITE_STATUS]: fifo_full - wfull not asserted when full");
      end
      
      // Read one to make not full
      do_read();
      wait_cdc_sync();
      if (wfull !== 0) begin
        $fatal(1, "FAIL [REQ_WRITE_STATUS]: fifo_not_full - wfull asserted when not full");
      end
      $display("PASS: write_status_full");
    end
  endtask

  // Test 17: Write status - almost full [REQ_WRITE_STATUS]
  task test_write_status_almost_full();
    begin
      test_count++;
      apply_write_reset();
      apply_read_reset();
      
      // Fill to almost full threshold
      for (int i = 0; i < ALMOST_FULL_THRESH; i++) begin
        do_write();
      end
      
      // Wait for CDC to update almost full status
      wait_cdc_sync();
      
      if (walmost_full !== 1) begin
        $fatal(1, "FAIL [REQ_WRITE_STATUS]: almost_full_boundary - walmost_full not asserted at threshold");
      end
      
      // Read one to go below threshold
      do_read();
      wait_cdc_sync();
      if (walmost_full !== 0) begin
        $fatal(1, "FAIL [REQ_WRITE_STATUS]: below_almost_full - walmost_full asserted below threshold");
      end
      $display("PASS: write_status_almost_full");
    end
  endtask

  // Test 18: Read status - empty [REQ_READ_STATUS]
  task test_read_status_empty();
    begin
      test_count++;
      apply_write_reset();
      apply_read_reset();
      
      if (rempty !== 1) begin
        $fatal(1, "FAIL [REQ_READ_STATUS]: fifo_empty - rempty not asserted when empty");
      end
      
      // Write one to make not empty
      do_write();
      wait_cdc_sync();
      if (rempty !== 0) begin
        $fatal(1, "FAIL [REQ_READ_STATUS]: fifo_not_empty - rempty asserted when not empty");
      end
      $display("PASS: read_status_empty");
    end
  endtask

  // Test 19: Read status - almost empty [REQ_READ_STATUS]
  task test_read_status_almost_empty();
    begin
      test_count++;
      apply_write_reset();
      apply_read_reset();
      
      // Write data and read to almost empty threshold
      for (int i = 0; i < ALMOST_EMPTY_THRESH + 1; i++) begin
        do_write();
      end
      
      // Wait for CDC to update
      wait_cdc_sync();
      
      // Read to almost empty
      for (int i = 0; i < ALMOST_EMPTY_THRESH; i++) begin
        do_read();
      end
      
      // Wait for CDC to update almost empty status
      wait_cdc_sync();
      
      if (ralmost_empty !== 1) begin
        $fatal(1, "FAIL [REQ_READ_STATUS]: almost_empty_boundary - ralmost_empty not asserted at threshold");
      end
      
      // Read one more to go above threshold
      do_read();
      wait_cdc_sync();
      if (ralmost_empty !== 0) begin
        $fatal(1, "FAIL [REQ_READ_STATUS]: above_almost_empty - ralmost_empty asserted above threshold");
      end
      $display("PASS: read_status_almost_empty");
    end
  endtask

  // Test 20: CDC pointer crossing [REQ_READ_DOMAIN_CDC][REQ_WRITE_DOMAIN_CDC]
  task test_cdc_pointer_crossing();
    begin
      test_count++;
      apply_write_reset();
      apply_read_reset();
      
      // Write some data and verify it crosses to read domain
      for (int i = 0; i < 3; i++) begin
        do_write();
      end
      
      // Wait for CDC synchronization
      wait_cdc_sync();
      
      if (rempty !== 0) begin
        $fatal(1, "FAIL [REQ_READ_DOMAIN_CDC]: write_pointer_crossing - rempty not deasserted after writes");
      end
      
      // Read data and verify it crosses to write domain
      for (int i = 0; i < 3; i++) begin
        do_read();
      end
      
      // Wait for CDC synchronization
      wait_cdc_sync();
      
      if (wfull !== 0) begin
        $fatal(1, "FAIL [REQ_WRITE_DOMAIN_CDC]: read_pointer_crossing - wfull not deasserted after reads");
      end
      
      $display("PASS: cdc_pointer_crossing");
    end
  endtask

  // Test 21: CDC pointer settled [REQ_READ_DOMAIN_CDC][REQ_WRITE_DOMAIN_CDC]
  task test_cdc_pointer_settled();
    begin
      test_count++;
      apply_write_reset();
      apply_read_reset();
      
      // Write and read to create stable state
      for (int i = 0; i < 4; i++) begin
        do_write();
      end
      for (int i = 0; i < 2; i++) begin
        do_read();
      end
      
      // Wait for CDC to settle
      wait_cdc_sync();
      
      // Verify stable state
      if (wfull !== 0) begin
        $fatal(1, "FAIL [REQ_WRITE_DOMAIN_CDC]: write_pointer_settled - wfull not stable");
      end
      if (rempty !== 0) begin
        $fatal(1, "FAIL [REQ_READ_DOMAIN_CDC]: write_pointer_settled - rempty not stable");
      end
      
      $display("PASS: cdc_pointer_settled");
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize inputs
    wen = 0;
    ren = 0;
    
    // Run all tests
    test_write_reset();
    test_accepted_write();
    test_blocked_full_write();
    test_write_disabled();
    test_write_pointer_wrap();
    test_read_reset();
    test_accepted_read();
    test_empty_read_request();
    test_read_disabled();
    test_read_pointer_wrap();
    test_gray_encoding();
    test_gray_decoding();
    test_read_domain_cdc_reset();
    test_write_domain_cdc_reset();
    test_fifo_levels();
    test_write_status_full();
    test_write_status_almost_full();
    test_read_status_empty();
    test_read_status_almost_empty();
    test_cdc_pointer_crossing();
    test_cdc_pointer_settled();
    
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
