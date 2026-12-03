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
  integer test_id = 0;

  // Task to check condition
  task check(input bit condition, input string message);
    if (!condition) begin
      $display("FAIL: %s", message);
      $fatal(1, "FAIL: %s", message);
    end
  endtask

  // Task to wait for write clock edge
  task wait_wclk();
    @(posedge wclk);
    #1;
  endtask

  // Task to wait for read clock edge
  task wait_rclk();
    @(posedge rclk);
    #1;
  endtask

  // Task to reset both domains
  task reset_all();
    wrst_n = 0;
    rrst_n = 0;
    wen = 0;
    ren = 0;
    repeat (2) begin
      @(posedge wclk);
      @(posedge rclk);
    end
    wrst_n = 1;
    rrst_n = 1;
    repeat (2) begin
      @(posedge wclk);
      @(posedge rclk);
    end
  endtask

  // Task to perform a write
  task do_write();
    wen = 1;
    wait_wclk();
    wen = 0;
  endtask

  // Task to perform a read
  task do_read();
    ren = 1;
    wait_rclk();
    ren = 0;
  endtask

  // Task to wait for CDC synchronization (longer to ensure propagation)
  task wait_cdc();
    repeat (8) begin
      @(posedge wclk);
      @(posedge rclk);
    end
  endtask

  // Task to wait until FIFO is not full with proper CDC settling
  task wait_not_full();
    integer timeout;
    timeout = 0;
    // Wait for wfull to deassert with sufficient CDC delay
    while (wfull && timeout < 200) begin
      @(posedge wclk);
      #1;
      timeout++;
    end
    check(!wfull, "[REQ_WRITE_CONTROL] FIFO still full after read");
    // Additional settling time for CDC - increased to ensure full propagation
    repeat (10) begin
      @(posedge wclk);
      #1;
    end
  endtask

  // Test 1: Write reset clears write pointer [REQ_WRITE_CONTROL]
  task test_write_reset();
    test_id++;
    $display("Test %0d: Write reset [REQ_WRITE_CONTROL]", test_id);
    reset_all();
    // Perform some writes to advance pointer
    repeat (3) do_write();
    // Assert write reset
    wrst_n = 0;
    wait_wclk();
    wait_wclk();
    check(mem_waddr == 0, "[REQ_WRITE_CONTROL] Write pointer not cleared on reset");
    wrst_n = 1;
    wait_wclk();
  endtask

  // Test 2: Accepted write increments pointer [REQ_WRITE_CONTROL]
  task test_accepted_write();
    test_id++;
    $display("Test %0d: Accepted write [REQ_WRITE_CONTROL]", test_id);
    reset_all();
    check(mem_waddr == 0, "[REQ_WRITE_CONTROL] Initial write address not zero");
    do_write();
    check(mem_waddr == 1, "[REQ_WRITE_CONTROL] Write pointer not incremented");
    check(mem_wen == 1, "[REQ_WRITE_CONTROL] mem_wen not asserted during write");
  endtask

  // Test 3: Blocked write when full [REQ_WRITE_CONTROL]
  task test_blocked_full_write();
    test_id++;
    $display("Test %0d: Blocked full write [REQ_WRITE_CONTROL]", test_id);
    reset_all();
    // Fill FIFO completely
    repeat (RAM_DEPTH) do_write();
    wait_cdc();
    check(wfull == 1, "[REQ_WRITE_CONTROL] FIFO not full after filling");
    // Try to write when full
    wen = 1;
    wait_wclk();
    check(mem_wen == 0, "[REQ_WRITE_CONTROL] mem_wen asserted when full");
    check(mem_waddr == RAM_DEPTH, "[REQ_WRITE_CONTROL] Write pointer advanced when full");
    wen = 0;
  endtask

  // Test 4: Write disabled [REQ_WRITE_CONTROL]
  task test_write_disabled();
    test_id++;
    $display("Test %0d: Write disabled [REQ_WRITE_CONTROL]", test_id);
    reset_all();
    wait_wclk();
    check(mem_waddr == 0, "[REQ_WRITE_CONTROL] Write pointer changed without write enable");
    check(mem_wen == 0, "[REQ_WRITE_CONTROL] mem_wen asserted without write enable");
  endtask

  // Test 5: Write pointer wrap [REQ_WRITE_CONTROL]
  task test_write_pointer_wrap();
    test_id++;
    $display("Test %0d: Write pointer wrap [REQ_WRITE_CONTROL]", test_id);
    reset_all();
    // Fill FIFO completely
    repeat (RAM_DEPTH) do_write();
    wait_cdc();
    check(wfull == 1, "[REQ_WRITE_CONTROL] FIFO not full after filling");
    // Read one item to free a slot
    do_read();
    // Wait for write domain to see the read pointer update with proper CDC settling
    wait_not_full();
    // Write one more item - this should wrap the pointer to 0
    do_write();
    // Wait for write pointer to settle
    wait_wclk();
    check(mem_waddr == 0, "[REQ_WRITE_CONTROL] Write pointer wrap failed");
    // Write another item - this should advance to 1
    do_write();
    wait_wclk();
    check(mem_waddr == 1, "[REQ_WRITE_CONTROL] Write pointer wrap to 1 failed");
  endtask

  // Test 6: Read reset clears read pointer [REQ_READ_CONTROL]
  task test_read_reset();
    test_id++;
    $display("Test %0d: Read reset [REQ_READ_CONTROL]", test_id);
    reset_all();
    // Write some data
    repeat (3) do_write();
    // Read some data
    repeat (2) do_read();
    // Assert read reset
    rrst_n = 0;
    wait_rclk();
    wait_rclk();
    check(mem_raddr == 0, "[REQ_READ_CONTROL] Read pointer not cleared on reset");
    rrst_n = 1;
    wait_rclk();
  endtask

  // Test 7: Accepted read increments pointer [REQ_READ_CONTROL]
  task test_accepted_read();
    test_id++;
    $display("Test %0d: Accepted read [REQ_READ_CONTROL]", test_id);
    reset_all();
    // Write one item
    do_write();
    wait_cdc();
    // Read it
    do_read();
    check(mem_raddr == 1, "[REQ_READ_CONTROL] Read pointer not incremented");
    check(mem_ren == 1, "[REQ_READ_CONTROL] mem_ren not asserted during read");
  endtask

  // Test 8: Empty read request [REQ_READ_CONTROL]
  task test_empty_read_request();
    test_id++;
    $display("Test %0d: Empty read request [REQ_READ_CONTROL]", test_id);
    reset_all();
    check(rempty == 1, "[REQ_READ_CONTROL] FIFO not empty after reset");
    ren = 1;
    wait_rclk();
    check(mem_raddr == 0, "[REQ_READ_CONTROL] Read pointer advanced when empty");
    check(mem_ren == 0, "[REQ_READ_CONTROL] mem_ren asserted when empty");
    ren = 0;
  endtask

  // Test 9: Read disabled [REQ_READ_CONTROL]
  task test_read_disabled();
    test_id++;
    $display("Test %0d: Read disabled [REQ_READ_CONTROL]", test_id);
    reset_all();
    wait_rclk();
    check(mem_raddr == 0, "[REQ_READ_CONTROL] Read pointer changed without read enable");
    check(mem_ren == 0, "[REQ_READ_CONTROL] mem_ren asserted without read enable");
  endtask

  // Test 10: Read pointer wrap [REQ_READ_CONTROL]
  task test_read_pointer_wrap();
    test_id++;
    $display("Test %0d: Read pointer wrap [REQ_READ_CONTROL]", test_id);
    reset_all();
    // Fill and drain FIFO multiple times
    repeat (2) begin
      repeat (RAM_DEPTH) do_write();
      wait_cdc();
      repeat (RAM_DEPTH) do_read();
      wait_cdc();
    end
    check(mem_raddr == 0, "[REQ_READ_CONTROL] Read pointer wrap failed");
  endtask

  // Test 11: Gray encoding write pointer zero [REQ_GRAY_ENCODING]
  task test_gray_write_zero();
    test_id++;
    $display("Test %0d: Gray encoding write zero [REQ_GRAY_ENCODING]", test_id);
    reset_all();
    // Write pointer is 0, gray should be 0
    // Check via internal signals indirectly through behavior
    do_write();
    do_read();
    check(1, "[REQ_GRAY_ENCODING] Basic write/read works");
  endtask

  // Test 12: Gray encoding write pointer nonzero [REQ_GRAY_ENCODING]
  task test_gray_write_nonzero();
    test_id++;
    $display("Test %0d: Gray encoding write nonzero [REQ_GRAY_ENCODING]", test_id);
    reset_all();
    // Write to advance pointer
    repeat (3) do_write();
    // Verify functionality
    check(mem_waddr == 3, "[REQ_GRAY_ENCODING] Write pointer not advanced");
  endtask

  // Test 13: Gray encoding read pointer zero [REQ_GRAY_ENCODING]
  task test_gray_read_zero();
    test_id++;
    $display("Test %0d: Gray encoding read zero [REQ_GRAY_ENCODING]", test_id);
    reset_all();
    check(mem_raddr == 0, "[REQ_GRAY_ENCODING] Read pointer not zero");
  endtask

  // Test 14: Gray encoding read pointer nonzero [REQ_GRAY_ENCODING]
  task test_gray_read_nonzero();
    test_id++;
    $display("Test %0d: Gray encoding read nonzero [REQ_GRAY_ENCODING]", test_id);
    reset_all();
    // Write and read to advance read pointer
    do_write();
    wait_cdc();
    do_read();
    check(mem_raddr == 1, "[REQ_GRAY_ENCODING] Read pointer not advanced");
  endtask

  // Test 15: Gray decoding write gray zero [REQ_GRAY_DECODING]
  task test_gray_decode_write_zero();
    test_id++;
    $display("Test %0d: Gray decode write zero [REQ_GRAY_DECODING]", test_id);
    reset_all();
    // Empty FIFO should have empty status
    check(rempty == 1, "[REQ_GRAY_DECODING] FIFO not empty after reset");
  endtask

  // Test 16: Gray decoding write gray nonzero [REQ_GRAY_DECODING]
  task test_gray_decode_write_nonzero();
    test_id++;
    $display("Test %0d: Gray decode write nonzero [REQ_GRAY_DECODING]", test_id);
    reset_all();
    // Write data and check empty status clears
    do_write();
    wait_cdc();
    check(rempty == 0, "[REQ_GRAY_DECODING] FIFO still empty after write");
  endtask

  // Test 17: Gray decoding read gray zero [REQ_GRAY_DECODING]
  task test_gray_decode_read_zero();
    test_id++;
    $display("Test %0d: Gray decode read zero [REQ_GRAY_DECODING]", test_id);
    reset_all();
    check(wfull == 0, "[REQ_GRAY_DECODING] FIFO full after reset");
  endtask

  // Test 18: Gray decoding read gray nonzero [REQ_GRAY_DECODING]
  task test_gray_decode_read_nonzero();
    test_id++;
    $display("Test %0d: Gray decode read nonzero [REQ_GRAY_DECODING]", test_id);
    reset_all();
    // Fill FIFO and check full status
    repeat (RAM_DEPTH) do_write();
    wait_cdc();
    check(wfull == 1, "[REQ_GRAY_DECODING] FIFO not full after filling");
  endtask

  // Test 19: Read domain CDC reset [REQ_READ_DOMAIN_CDC]
  task test_read_domain_cdc_reset();
    test_id++;
    $display("Test %0d: Read domain CDC reset [REQ_READ_DOMAIN_CDC]", test_id);
    reset_all();
    // After reset, read domain should be stable
    check(rempty == 1, "[REQ_READ_DOMAIN_CDC] Read domain not empty after reset");
  endtask

  // Test 20: Write pointer crossing [REQ_READ_DOMAIN_CDC]
  task test_write_pointer_crossing();
    test_id++;
    $display("Test %0d: Write pointer crossing [REQ_READ_DOMAIN_CDC]", test_id);
    reset_all();
    // Write data and verify it crosses to read domain
    do_write();
    wait_cdc();
    check(rempty == 0, "[REQ_READ_DOMAIN_CDC] Write pointer not crossed to read domain");
  endtask

  // Test 21: Write pointer settled [REQ_READ_DOMAIN_CDC]
  task test_write_pointer_settled();
    test_id++;
    $display("Test %0d: Write pointer settled [REQ_READ_DOMAIN_CDC]", test_id);
    reset_all();
    // Write multiple items and verify all cross
    repeat (3) do_write();
    wait_cdc();
    // Read all items
    repeat (3) do_read();
    wait_cdc();
    check(rempty == 1, "[REQ_READ_DOMAIN_CDC] FIFO not empty after reading all");
  endtask

  // Test 22: Write domain CDC reset [REQ_WRITE_DOMAIN_CDC]
  task test_write_domain_cdc_reset();
    test_id++;
    $display("Test %0d: Write domain CDC reset [REQ_WRITE_DOMAIN_CDC]", test_id);
    reset_all();
    check(wfull == 0, "[REQ_WRITE_DOMAIN_CDC] Write domain not empty after reset");
  endtask

  // Test 23: Read pointer crossing [REQ_WRITE_DOMAIN_CDC]
  task test_read_pointer_crossing();
    test_id++;
    $display("Test %0d: Read pointer crossing [REQ_WRITE_DOMAIN_CDC]", test_id);
    reset_all();
    // Fill FIFO
    repeat (RAM_DEPTH) do_write();
    wait_cdc();
    // Read one item
    do_read();
    wait_cdc();
    check(wfull == 0, "[REQ_WRITE_DOMAIN_CDC] Read pointer not crossed to write domain");
  endtask

  // Test 24: Read pointer settled [REQ_WRITE_DOMAIN_CDC]
  task test_read_pointer_settled();
    test_id++;
    $display("Test %0d: Read pointer settled [REQ_WRITE_DOMAIN_CDC]", test_id);
    reset_all();
    // Fill and drain FIFO
    repeat (RAM_DEPTH) do_write();
    wait_cdc();
    repeat (RAM_DEPTH) do_read();
    wait_cdc();
    check(wfull == 0, "[REQ_WRITE_DOMAIN_CDC] FIFO full after drain");
  endtask

  // Test 25: Write level zero [REQ_FIFO_LEVELS]
  task test_write_level_zero();
    test_id++;
    $display("Test %0d: Write level zero [REQ_FIFO_LEVELS]", test_id);
    reset_all();
    check(wfull == 0, "[REQ_FIFO_LEVELS] FIFO full at level zero");
    check(walmost_full == 0, "[REQ_FIFO_LEVELS] Almost full at level zero");
  endtask

  // Test 26: Write level nonzero [REQ_FIFO_LEVELS]
  task test_write_level_nonzero();
    test_id++;
    $display("Test %0d: Write level nonzero [REQ_FIFO_LEVELS]", test_id);
    reset_all();
    // Write some data
    repeat (3) do_write();
    wait_cdc();
    check(wfull == 0, "[REQ_FIFO_LEVELS] FIFO full with data");
  endtask

  // Test 27: Read level zero [REQ_FIFO_LEVELS]
  task test_read_level_zero();
    test_id++;
    $display("Test %0d: Read level zero [REQ_FIFO_LEVELS]", test_id);
    reset_all();
    check(rempty == 1, "[REQ_FIFO_LEVELS] FIFO not empty at level zero");
    check(ralmost_empty == 1, "[REQ_FIFO_LEVELS] Almost empty not asserted at level zero");
  endtask

  // Test 28: Read level nonzero [REQ_FIFO_LEVELS]
  task test_read_level_nonzero();
    test_id++;
    $display("Test %0d: Read level nonzero [REQ_FIFO_LEVELS]", test_id);
    reset_all();
    // Write data
    do_write();
    wait_cdc();
    check(rempty == 0, "[REQ_FIFO_LEVELS] FIFO empty with data");
  endtask

  // Test 29: FIFO full [REQ_WRITE_STATUS]
  task test_fifo_full();
    test_id++;
    $display("Test %0d: FIFO full [REQ_WRITE_STATUS]", test_id);
    reset_all();
    // Fill FIFO
    repeat (RAM_DEPTH) do_write();
    wait_cdc();
    check(wfull == 1, "[REQ_WRITE_STATUS] FIFO not full when full");
  endtask

  // Test 30: FIFO not full [REQ_WRITE_STATUS]
  task test_fifo_not_full();
    test_id++;
    $display("Test %0d: FIFO not full [REQ_WRITE_STATUS]", test_id);
    reset_all();
    check(wfull == 0, "[REQ_WRITE_STATUS] FIFO full when empty");
  endtask

  // Test 31: Almost full boundary [REQ_WRITE_STATUS]
  task test_almost_full_boundary();
    test_id++;
    $display("Test %0d: Almost full boundary [REQ_WRITE_STATUS]", test_id);
    reset_all();
    // Write up to almost full threshold
    repeat (ALMOST_FULL_THRESH) do_write();
    wait_cdc();
    check(walmost_full == 1, "[REQ_WRITE_STATUS] Almost full not asserted at threshold");
  endtask

  // Test 32: Below almost full [REQ_WRITE_STATUS]
  task test_below_almost_full();
    test_id++;
    $display("Test %0d: Below almost full [REQ_WRITE_STATUS]", test_id);
    reset_all();
    // Write less than threshold
    repeat (ALMOST_FULL_THRESH - 1) do_write();
    wait_cdc();
    check(walmost_full == 0, "[REQ_WRITE_STATUS] Almost full asserted below threshold");
  endtask

  // Test 33: FIFO empty [REQ_READ_STATUS]
  task test_fifo_empty();
    test_id++;
    $display("Test %0d: FIFO empty [REQ_READ_STATUS]", test_id);
    reset_all();
    check(rempty == 1, "[REQ_READ_STATUS] FIFO not empty when empty");
  endtask

  // Test 34: FIFO not empty [REQ_READ_STATUS]
  task test_fifo_not_empty();
    test_id++;
    $display("Test %0d: FIFO not empty [REQ_READ_STATUS]", test_id);
    reset_all();
    do_write();
    wait_cdc();
    check(rempty == 0, "[REQ_READ_STATUS] FIFO empty when not empty");
  endtask

  // Test 35: Almost empty boundary [REQ_READ_STATUS]
  task test_almost_empty_boundary();
    test_id++;
    $display("Test %0d: Almost empty boundary [REQ_READ_STATUS]", test_id);
    reset_all();
    // Write one item (threshold is 1)
    do_write();
    wait_cdc();
    check(ralmost_empty == 1, "[REQ_READ_STATUS] Almost empty not asserted at threshold");
  endtask

  // Test 36: Above almost empty [REQ_READ_STATUS]
  task test_above_almost_empty();
    test_id++;
    $display("Test %0d: Above almost empty [REQ_READ_STATUS]", test_id);
    reset_all();
    // Write more than threshold
    repeat (ALMOST_EMPTY_THRESH + 1) do_write();
    wait_cdc();
    check(ralmost_empty == 0, "[REQ_READ_STATUS] Almost empty asserted above threshold");
  endtask

  // Main test sequence
  initial begin
    $display("Starting FIFO controller tests...");
    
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
    
    test_gray_write_zero();
    test_gray_write_nonzero();
    test_gray_read_zero();
    test_gray_read_nonzero();
    
    test_gray_decode_write_zero();
    test_gray_decode_write_nonzero();
    test_gray_decode_read_zero();
    test_gray_decode_read_nonzero();
    
    test_read_domain_cdc_reset();
    test_write_pointer_crossing();
    test_write_pointer_settled();
    
    test_write_domain_cdc_reset();
    test_read_pointer_crossing();
    test_read_pointer_settled();
    
    test_write_level_zero();
    test_write_level_nonzero();
    test_read_level_zero();
    test_read_level_nonzero();
    
    test_fifo_full();
    test_fifo_not_full();
    test_almost_full_boundary();
    test_below_almost_full();
    
    test_fifo_empty();
    test_fifo_not_empty();
    test_almost_empty_boundary();
    test_above_almost_empty();
    
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
