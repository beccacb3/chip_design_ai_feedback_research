module tb_REQ_ACKNOWLEDGMENT_GENERATION;
  // DUT signals
  logic i_clk = 0;
  logic i_req = 0;
  logic i_write = 0;
  logic [127:0] i_wdata = 0;
  logic [15:0] i_be = 0;
  logic [31:0] i_addr = 0;
  logic [127:0] o_rdata;
  logic o_ack;
  logic o_valid;
  logic i_accepted = 0;
  logic o_write;
  logic [127:0] o_wdata;
  logic [15:0] o_be;
  logic [31:0] o_addr;
  logic [127:0] i_rdata = 0;
  logic i_rdata_valid = 0;

  // DUT instantiation
  a25_wishbone_buf dut (
    .i_clk(i_clk),
    .i_req(i_req),
    .i_write(i_write),
    .i_wdata(i_wdata),
    .i_be(i_be),
    .i_addr(i_addr),
    .o_rdata(o_rdata),
    .o_ack(o_ack),
    .o_valid(o_valid),
    .i_accepted(i_accepted),
    .o_write(o_write),
    .o_wdata(o_wdata),
    .o_be(o_be),
    .o_addr(o_addr),
    .i_rdata(i_rdata),
    .i_rdata_valid(i_rdata_valid)
  );

  // Clock generation
  always #5 i_clk = ~i_clk;

  // Test state
  int test_count = 0;

  // Task to apply a request
  task apply_request(input logic write, input logic [127:0] wdata, 
                     input logic [15:0] be, input logic [31:0] addr);
    @(negedge i_clk);
    i_req = 1;
    i_write = write;
    i_wdata = wdata;
    i_be = be;
    i_addr = addr;
    @(negedge i_clk);
    i_req = 0;
  endtask

  // Task to wait for ack
  task wait_for_ack();
    int timeout;
    timeout = 0;
    while (!o_ack) begin
      @(posedge i_clk);
      timeout++;
      if (timeout > 20) begin
        $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Timeout waiting for ack");
      end
    end
  endtask

  // Task to check ack is low
  task check_ack_low();
    @(negedge i_clk);
    if (o_ack !== 0) begin
      $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] o_ack should be low, got %0d", o_ack);
    end
  endtask

  // Test 1: ack_direct_write - Write request accepted directly (buffer empty)
  initial begin
    int timeout;
    // Reset state
    @(negedge i_clk);
    i_req = 0;
    i_write = 0;
    i_accepted = 0;
    i_rdata_valid = 0;
    
    // Wait a few cycles for reset
    repeat(3) @(negedge i_clk);
    
    // Test direct write ack
    $display("Test: ack_direct_write");
    apply_request(1, 128'hDEAD_BEEF, 16'hFFFF, 32'h0000_1000);
    
    // Wait for ack
    wait_for_ack();
    
    // Check ack is high
    @(negedge i_clk);
    if (o_ack !== 1) begin
      $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Direct write should assert o_ack");
    end
    
    // Check outputs match request
    if (o_write !== 1 || o_wdata !== 128'hDEAD_BEEF || 
        o_be !== 16'hFFFF || o_addr !== 32'h0000_1000) begin
      $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Direct write outputs mismatch");
    end
    
    // Accept the request
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    
    // Check ack goes low
    check_ack_low();
    test_count++;
  end

  // Test 2: ack_read_data_valid - Read request ack when data valid
  initial begin
    int timeout;
    // Wait for test 1 to complete
    @(posedge i_clk);
    #20;
    
    $display("Test: ack_read_data_valid");
    // Apply read request
    apply_request(0, 128'h0, 16'h0, 32'h0000_2000);
    
    // Wait for valid signal
    timeout = 0;
    while (!o_valid) begin
      @(posedge i_clk);
      timeout++;
      if (timeout > 20) begin
        $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Timeout waiting for o_valid");
      end
    end
    
    // Accept the read request
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    
    // Check ack is low before data valid
    check_ack_low();
    
    // Provide read data
    @(negedge i_clk);
    i_rdata = 128'hCAFE_F00D;
    i_rdata_valid = 1;
    
    // Wait for ack
    wait_for_ack();
    
    // Check ack and data
    @(negedge i_clk);
    if (o_ack !== 1) begin
      $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Read data valid should assert o_ack");
    end
    if (o_rdata !== 128'hCAFE_F00D) begin
      $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Read data mismatch");
    end
    
    // Clear data valid
    @(negedge i_clk);
    i_rdata_valid = 0;
    
    // Check ack goes low
    check_ack_low();
    test_count++;
  end

  // Test 3: ack_owed_pop - Acknowledgment owed satisfied by pop
  initial begin
    int timeout;
    // Wait for test 2 to complete
    @(posedge i_clk);
    #20;
    
    $display("Test: ack_owed_pop");
    
    // Fill buffer with two writes
    // First write - will be accepted directly
    apply_request(1, 128'hAAAA_AAAA, 16'h00FF, 32'h0000_3000);
    wait_for_ack();
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    check_ack_low();
    
    // Second write - should be buffered
    apply_request(1, 128'hBBBB_BBBB, 16'hFF00, 32'h0000_4000);
    
    // Wait for valid (buffer not empty)
    timeout = 0;
    while (!o_valid) begin
      @(posedge i_clk);
      timeout++;
      if (timeout > 20) begin
        $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Timeout waiting for o_valid");
      end
    end
    
    // Check ack is low (write is buffered, not yet acknowledged)
    check_ack_low();
    
    // Accept the first write (pop from buffer)
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    
    // Wait for ack (owed ack from pop)
    wait_for_ack();
    
    // Check ack is high
    @(negedge i_clk);
    if (o_ack !== 1) begin
      $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Owed ack should be asserted after pop");
    end
    
    // Check that the second write is now being output
    if (o_wdata !== 128'hBBBB_BBBB || o_addr !== 32'h0000_4000) begin
      $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Buffered write outputs mismatch");
    end
    
    // Accept the second write
    @(negedge i_clk);
    i_accepted = 1;
    @(negedge i_clk);
    i_accepted = 0;
    
    // Check ack goes low
    check_ack_low();
    test_count++;
  end

  // Final check
  initial begin
    // Wait for all tests to complete
    #200;
    
    if (test_count !== 3) begin
      $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Expected 3 tests, got %0d", test_count);
    end
    
    $display("PASS: [REQ_ACKNOWLEDGMENT_GENERATION]");
    $finish;
  end

endmodule
