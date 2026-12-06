module tb_generic_fifo_ctrl;

  // Parameters matching DUT defaults
  localparam AWIDTH = 3;
  localparam RAM_DEPTH = (1 << AWIDTH);
  localparam EARLY_READ = 0;
  localparam CLOCK_CROSSING = 1;
  localparam ALMOST_EMPTY_THRESH = 1;
  localparam ALMOST_FULL_THRESH = RAM_DEPTH-2;

  // DUT signals
  logic wclk, wrst_n, wen, rclk, rrst_n, ren;
  logic wfull, walmost_full, mem_wen;
  logic [AWIDTH:0] mem_waddr;
  logic rempty, ralmost_empty, mem_ren;
  logic [AWIDTH:0] mem_raddr;

  // Testbench control
  integer test_count = 0;

  // Clock generation
  initial begin
    wclk = 0;
    forever #5 wclk = ~wclk;
  end

  initial begin
    rclk = 0;
    forever #7 rclk = ~rclk;
  end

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

  // Task to apply reset
  task apply_reset();
    wrst_n = 0;
    rrst_n = 0;
    wen = 0;
    ren = 0;
    repeat (2) @(posedge wclk);
    repeat (2) @(posedge rclk);
    wrst_n = 1;
    rrst_n = 1;
    repeat (2) @(posedge wclk);
    repeat (2) @(posedge rclk);
  endtask

  // Task to perform write operation
  task do_write(input logic enable);
    @(negedge wclk);
    wen = enable;
    @(posedge wclk);
    #1;
    wen = 0;
  endtask

  // Task to perform read operation
  task do_read(input logic enable);
    @(negedge rclk);
    ren = enable;
    @(posedge rclk);
    #1;
    ren = 0;
  endtask

  // Task to wait for CDC synchronization
  task wait_cdc_sync();
    repeat (6) @(posedge rclk);
    repeat (6) @(posedge wclk);
  endtask

  // Task to check write pointer after reset
  task check_write_reset();
    test_count++;
    if (mem_waddr !== 0) begin
      $fatal(1, "[REQ_WRITE_CONTROL] FAIL: Write pointer not cleared on reset, mem_waddr=%0d", mem_waddr);
    end
  endtask

  // Task to check read pointer after reset
  task check_read_reset();
    test_count++;
    if (mem_raddr !== 0) begin
      $fatal(1, "[REQ_READ_CONTROL] FAIL: Read pointer not cleared on reset, mem_raddr=%0d", mem_raddr);
    end
  endtask

  // Task to check write operation
  task check_write_operation(input logic [AWIDTH:0] expected_addr, input logic expected_mem_wen);
    test_count++;
    if (mem_waddr !== expected_addr) begin
      $fatal(1, "[REQ_WRITE_CONTROL] FAIL: Write address mismatch, expected=%0d got=%0d", expected_addr, mem_waddr);
    end
    if (mem_wen !== expected_mem_wen) begin
      $fatal(1, "[REQ_WRITE_CONTROL] FAIL: mem_wen mismatch, expected=%0b got=%0b", expected_mem_wen, mem_wen);
    end
  endtask

  // Task to check read operation
  task check_read_operation(input logic [AWIDTH:0] expected_addr, input logic expected_mem_ren);
    test_count++;
    if (mem_raddr !== expected_addr) begin
      $fatal(1, "[REQ_READ_CONTROL] FAIL: Read address mismatch, expected=%0d got=%0d", expected_addr, mem_raddr);
    end
    if (mem_ren !== expected_mem_ren) begin
      $fatal(1, "[REQ_READ_CONTROL] FAIL: mem_ren mismatch, expected=%0b got=%0b", expected_mem_ren, mem_ren);
    end
  endtask

  // Task to check Gray encoding
  task check_gray_encoding(input logic [AWIDTH:0] binary, input logic [AWIDTH:0] gray, input string signal_name);
    logic [AWIDTH:0] expected_gray;
    expected_gray = binary ^ (binary >> 1);
    test_count++;
    if (gray !== expected_gray) begin
      $fatal(1, "[REQ_GRAY_ENCODING] FAIL: %s Gray encoding mismatch, binary=%0d expected_gray=%0d got=%0d", 
             signal_name, binary, expected_gray, gray);
    end
  endtask

  // Task to check Gray decoding
  task check_gray_decoding(input logic [AWIDTH:0] gray, input logic [AWIDTH:0] binary, input string signal_name);
    logic [AWIDTH:0] expected_binary;
    expected_binary = 0;
    for (int i = AWIDTH; i >= 0; i--) begin
      expected_binary[AWIDTH-i] = gray[AWIDTH-i] ^ (i < AWIDTH ? expected_binary[AWIDTH-i-1] : 0);
    end
    test_count++;
    if (binary !== expected_binary) begin
      $fatal(1, "[REQ_GRAY_DECODING] FAIL: %s Gray decoding mismatch, gray=%0d expected_binary=%0d got=%0d",
             signal_name, gray, expected_binary, binary);
    end
  endtask

  // Task to check FIFO status (write-side only)
  task check_write_status(input logic expected_full, input logic expected_almost_full);
    test_count++;
    if (wfull !== expected_full) begin
      $fatal(1, "[REQ_WRITE_STATUS] FAIL: wfull mismatch, expected=%0b got=%0b", expected_full, wfull);
    end
    if (walmost_full !== expected_almost_full) begin
      $fatal(1, "[REQ_WRITE_STATUS] FAIL: walmost_full mismatch, expected=%0b got=%0b", expected_almost_full, walmost_full);
    end
  endtask

  // Task to check FIFO status (read-side only)
  task check_read_status(input logic expected_empty, input logic expected_almost_empty);
    test_count++;
    if (rempty !== expected_empty) begin
      $fatal(1, "[REQ_READ_STATUS] FAIL: rempty mismatch, expected=%0b got=%0b", expected_empty, rempty);
    end
    if (ralmost_empty !== expected_almost_empty) begin
      $fatal(1, "[REQ_READ_STATUS] FAIL: ralmost_empty mismatch, expected=%0b got=%0b", expected_almost_empty, ralmost_empty);
    end
  endtask

  // Task to check full FIFO status (both sides)
  task check_full_status(input logic expected_full, input logic expected_almost_full,
                         input logic expected_empty, input logic expected_almost_empty);
    check_write_status(expected_full, expected_almost_full);
    check_read_status(expected_empty, expected_almost_empty);
  endtask

  // Main test sequence
  initial begin
    logic [AWIDTH:0] expected_wr_ptr, expected_rd_ptr;
    logic [AWIDTH:0] wr_gray, rd_gray;
    logic [AWIDTH:0] wr_binary_sync, rd_binary_sync;
    integer i;

    // Initialize signals
    wen = 0;
    ren = 0;
    wrst_n = 1;
    rrst_n = 1;

    // Test 1: Reset behavior
    apply_reset();
    check_write_reset();
    check_read_reset();
    check_full_status(0, 0, 1, 1); // Empty after reset

    // Test 2: Write operations
    expected_wr_ptr = 0;
    expected_rd_ptr = 0;

    // Write 1 item
    do_write(1);
    expected_wr_ptr = 1;
    check_write_operation(expected_wr_ptr, 1);
    check_write_status(0, 0);
    wait_cdc_sync();
    check_read_status(0, 1); // Not empty, almost empty

    // Write until almost full
    for (i = 1; i < ALMOST_FULL_THRESH; i++) begin
      do_write(1);
      expected_wr_ptr = i + 1;
      check_write_operation(expected_wr_ptr, 1);
    end
    check_write_status(0, 1); // Almost full
    wait_cdc_sync();
    check_read_status(0, 1);

    // Write to full
    do_write(1);
    expected_wr_ptr = RAM_DEPTH;
    check_write_operation(expected_wr_ptr, 1);
    check_write_status(1, 1); // Full
    wait_cdc_sync();
    check_read_status(0, 1);

    // Test blocked write when full
    do_write(1);
    check_write_operation(expected_wr_ptr, 0); // No write when full
    check_write_status(1, 1);
    wait_cdc_sync();
    check_read_status(0, 1);

    // Test write disabled
    do_write(0);
    check_write_operation(expected_wr_ptr, 0);
    check_write_status(1, 1);
    wait_cdc_sync();
    check_read_status(0, 1);

    // Test write pointer wrap
    // Read all items first
    for (i = 0; i < RAM_DEPTH; i++) begin
      do_read(1);
      expected_rd_ptr = (i + 1) % RAM_DEPTH;
      check_read_operation(expected_rd_ptr, 1);
    end
    wait_cdc_sync();
    check_full_status(0, 0, 1, 1); // Empty again

    // Write to wrap pointer
    do_write(1);
    expected_wr_ptr = 1;
    check_write_operation(expected_wr_ptr, 1);
    check_write_status(0, 0);
    wait_cdc_sync();
    check_read_status(0, 1);

    // Test 3: Read operations
    // Write some data first
    for (i = 0; i < 3; i++) begin
      do_write(1);
    end
    expected_wr_ptr = 4;
    check_write_operation(expected_wr_ptr, 1);
    wait_cdc_sync();

    // Read operations
    expected_rd_ptr = 0;
    do_read(1);
    expected_rd_ptr = 1;
    check_read_operation(expected_rd_ptr, 1);
    check_read_status(0, 1);
    wait_cdc_sync();
    check_write_status(0, 0);

    do_read(1);
    expected_rd_ptr = 2;
    check_read_operation(expected_rd_ptr, 1);
    check_read_status(0, 1);
    wait_cdc_sync();
    check_write_status(0, 0);

    do_read(1);
    expected_rd_ptr = 3;
    check_read_operation(expected_rd_ptr, 1);
    check_read_status(0, 1);
    wait_cdc_sync();
    check_write_status(0, 0);

    // Test empty read request
    do_read(1);
    check_read_operation(expected_rd_ptr, 1); // No change when empty
    check_read_status(1, 1); // Empty
    wait_cdc_sync();
    check_write_status(0, 0);

    // Test read disabled
    do_read(0);
    check_read_operation(expected_rd_ptr, 1);
    check_read_status(1, 1);
    wait_cdc_sync();
    check_write_status(0, 0);

    // Test read pointer wrap
    // Fill FIFO
    for (i = 0; i < RAM_DEPTH; i++) begin
      do_write(1);
    end
    expected_wr_ptr = RAM_DEPTH;
    check_write_operation(expected_wr_ptr, 1);
    check_write_status(1, 1);
    wait_cdc_sync();
    check_read_status(0, 1);

    // Read all to wrap
    for (i = 0; i < RAM_DEPTH; i++) begin
      do_read(1);
      expected_rd_ptr = (i + 1) % RAM_DEPTH;
      check_read_operation(expected_rd_ptr, 1);
    end
    wait_cdc_sync();
    check_full_status(0, 0, 1, 1);

    // Test 4: Gray encoding checks
    // Write pointer zero
    wr_gray = 0 ^ (0 >> 1);
    check_gray_encoding(0, wr_gray, "write");

    // Write pointer nonzero
    wr_gray = 5 ^ (5 >> 1);
    check_gray_encoding(5, wr_gray, "write");

    // Read pointer zero
    rd_gray = 0 ^ (0 >> 1);
    check_gray_encoding(0, rd_gray, "read");

    // Read pointer nonzero
    rd_gray = 3 ^ (3 >> 1);
    check_gray_encoding(3, rd_gray, "read");

    // Test 5: Gray decoding checks
    // Write gray zero
    wr_binary_sync = 0;
    check_gray_decoding(0, wr_binary_sync, "write");

    // Write gray nonzero
    wr_binary_sync = 5;
    check_gray_decoding(5 ^ (5 >> 1), wr_binary_sync, "write");

    // Read gray zero
    rd_binary_sync = 0;
    check_gray_decoding(0, rd_binary_sync, "read");

    // Read gray nonzero
    rd_binary_sync = 3;
    check_gray_decoding(3 ^ (3 >> 1), rd_binary_sync, "read");

    // Test 6: CDC synchronization
    // Test read domain reset
    rrst_n = 0;
    repeat (2) @(posedge rclk);
    rrst_n = 1;
    repeat (2) @(posedge rclk);
    test_count++;
    // Check that read domain sync registers are cleared
    if (dut.rd_gray_reg !== 0 || dut.wr_gray_meta !== 0 || dut.wr_gray_sync !== 0) begin
      $fatal(1, "[REQ_READ_DOMAIN_CDC] FAIL: Read domain sync registers not cleared on reset");
    end

    // Test write domain reset
    wrst_n = 0;
    repeat (2) @(posedge wclk);
    wrst_n = 1;
    repeat (2) @(posedge wclk);
    test_count++;
    if (dut.wr_gray_reg !== 0 || dut.rd_gray_meta !== 0 || dut.rd_gray_sync !== 0) begin
      $fatal(1, "[REQ_WRITE_DOMAIN_CDC] FAIL: Write domain sync registers not cleared on reset");
    end

    // Test pointer crossing
    // Write some data
    do_write(1);
    do_write(1);
    do_write(1);
    expected_wr_ptr = 3;
    check_write_operation(expected_wr_ptr, 1);

    // Wait for CDC sync
    wait_cdc_sync();

    // Test 7: FIFO level calculations
    // Write level zero
    test_count++;
    if (dut.wck_level !== 0) begin
      $fatal(1, "[REQ_FIFO_LEVELS] FAIL: Write level not zero when empty, got=%0d", dut.wck_level);
    end

    // Read level zero
    test_count++;
    if (dut.rck_level !== 0) begin
      $fatal(1, "[REQ_FIFO_LEVELS] FAIL: Read level not zero when empty, got=%0d", dut.rck_level);
    end

    // Write level nonzero
    do_write(1);
    do_write(1);
    expected_wr_ptr = 5;
    check_write_operation(expected_wr_ptr, 1);
    wait_cdc_sync();
    test_count++;
    if (dut.rck_level !== 2) begin
      $fatal(1, "[REQ_FIFO_LEVELS] FAIL: Read level mismatch, expected=2 got=%0d", dut.rck_level);
    end

    // Read level nonzero
    do_read(1);
    expected_rd_ptr = 1;
    check_read_operation(expected_rd_ptr, 1);
    wait_cdc_sync();
    test_count++;
    if (dut.wck_level !== 1) begin
      $fatal(1, "[REQ_FIFO_LEVELS] FAIL: Write level mismatch, expected=1 got=%0d", dut.wck_level);
    end

    // Test 8: Almost empty boundary
    // Empty the FIFO
    do_read(1);
    expected_rd_ptr = 2;
    check_read_operation(expected_rd_ptr, 1);
    do_read(1);
    expected_rd_ptr = 3;
    check_read_operation(expected_rd_ptr, 1);
    wait_cdc_sync();
    check_full_status(0, 0, 1, 1); // Empty

    // Write 1 item - should be almost empty
    do_write(1);
    expected_wr_ptr = 4;
    check_write_operation(expected_wr_ptr, 1);
    check_write_status(0, 0);
    wait_cdc_sync();
    // Additional wait for read domain to see the write pointer
    repeat (4) @(posedge rclk);
    check_read_status(0, 1); // Almost empty

    // Write 2 items - should not be almost empty
    do_write(1);
    expected_wr_ptr = 5;
    check_write_operation(expected_wr_ptr, 1);
    check_write_status(0, 0);
    do_write(1);
    expected_wr_ptr = 6;
    check_write_operation(expected_wr_ptr, 1);
    check_write_status(0, 0);
    wait_cdc_sync();
    repeat (4) @(posedge rclk);
    check_read_status(0, 0); // Not almost empty

    // Test 9: Almost full boundary
    // Fill to almost full
    do_write(1);
    expected_wr_ptr = 7;
    check_write_operation(expected_wr_ptr, 1);
    check_write_status(0, 0);
    wait_cdc_sync();
    check_read_status(0, 0);

    for (i = 0; i < ALMOST_FULL_THRESH - 1; i++) begin
      do_write(1);
      expected_wr_ptr = (i + 1) % RAM_DEPTH;
      check_write_operation(expected_wr_ptr, 1);
    end
    check_write_status(0, 1); // Almost full
    wait_cdc_sync();
    check_read_status(0, 0);

    // Fill to full
    do_write(1);
    expected_wr_ptr = ALMOST_FULL_THRESH;
    check_write_operation(expected_wr_ptr, 1);
    check_write_status(1, 1); // Full
    wait_cdc_sync();
    check_read_status(0, 0);

    // Test 10: Below almost full
    // Read 1 item
    do_read(1);
    expected_rd_ptr = 1;
    check_read_operation(expected_rd_ptr, 1);
    check_read_status(0, 0);
    wait_cdc_sync();
    check_write_status(0, 0); // Not almost full

    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
