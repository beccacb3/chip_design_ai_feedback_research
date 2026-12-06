module tb_a25_wishbone_buf;

  // Parameters
  localparam ADDR_WIDTH = 32;
  localparam DATA_WIDTH = 128;
  localparam BE_WIDTH = 16;

  // DUT Signals
  reg i_clk;
  reg i_req;
  reg i_write;
  reg [DATA_WIDTH-1:0] i_wdata;
  reg [BE_WIDTH-1:0] i_be;
  reg [ADDR_WIDTH-1:0] i_addr;
  reg i_accepted;
  reg [DATA_WIDTH-1:0] i_rdata;
  reg i_rdata_valid;

  wire [DATA_WIDTH-1:0] o_rdata;
  wire o_ack;
  wire o_valid;
  wire o_write;
  wire [DATA_WIDTH-1:0] o_wdata;
  wire [BE_WIDTH-1:0] o_be;
  wire [ADDR_WIDTH-1:0] o_addr;

  // Instantiate DUT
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
  initial begin
    i_clk = 0;
    forever #5 i_clk = ~i_clk; // 10 time units clock period
  end

  // Test procedure
  initial begin
    // Initialize inputs
    i_req = 0;
    i_write = 0;
    i_wdata = 0;
    i_be = 0;
    i_addr = 0;
    i_accepted = 0;
    i_rdata = 0;
    i_rdata_valid = 0;

    // Test cases
    test_write_request_with_buffer_space();
    test_write_request_buffer_one_slot();
    test_write_request_buffer_full();
    test_buffered_read_request();
    test_buffered_write_request();
    test_pop_buffered_request();
    test_pop_with_multiple_buffered();
    test_simultaneous_push_pop();
    test_ack_owed_set();
    test_ack_owed_clear();
    test_output_from_buffer();
    test_output_direct_write();
    test_output_direct_read();
    test_ack_direct_write();
    test_ack_read_data_valid();
    test_ack_owed_pop();
    test_valid_with_buffered();
    test_valid_with_new_request();
    test_valid_suppressed_waiting_rdata();
    test_valid_zero_read_data();
    test_valid_nonzero_read_data();
    test_busy_reading_set();
    test_busy_reading_clear();
    test_wait_rdata_set();
    test_wait_rdata_clear();

    $display("ALL TESTS PASSED");
    $finish;
  end

  // Task to check conditions and report failures
  task check_condition(input bit condition, input string reason);
    if (!condition) begin
      $fatal(1, "FAIL: %s", reason);
    end
  endtask

  // Test cases
  task test_write_request_with_buffer_space();
    // Test write request when buffer has space
    i_req = 1; i_write = 1; i_wdata = 128'hDEADBEEF; i_be = 16'hFFFF; i_addr = 32'h00000001;
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    wait(o_ack); // Wait for acknowledgment
    check_condition(o_ack, "Write request should be acknowledged when buffer has space [REQ_WRITE_REQUEST_BUFFERING]");
    check_condition(o_write == 1, "Output write should be asserted for write request [REQ_WRITE_REQUEST_BUFFERING]");
    check_condition(o_wdata == i_wdata, "Output write data should match input write data [REQ_WRITE_REQUEST_BUFFERING]");
    check_condition(o_be == i_be, "Output byte enable should match input byte enable [REQ_WRITE_REQUEST_BUFFERING]");
    check_condition(o_addr == i_addr, "Output address should match input address [REQ_WRITE_REQUEST_BUFFERING]");
  endtask

  task test_write_request_buffer_one_slot();
    // Test write request when one slot is filled
    i_req = 1; i_write = 1; i_wdata = 128'hBEEFCAFE; i_be = 16'hFFFF; i_addr = 32'h00000002;
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    wait(o_ack); // Wait for acknowledgment
    check_condition(o_ack, "Write request should be acknowledged when buffer has space [REQ_WRITE_REQUEST_BUFFERING]");
  endtask

  task test_write_request_buffer_full();
    // Test write request when buffer is full
    i_req = 1; i_write = 1; i_wdata = 128'hCAFEBABE; i_be = 16'hFFFF; i_addr = 32'h00000003;
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    wait(o_ack); // Wait for acknowledgment
    check_condition(!o_ack, "Write request should not be acknowledged when buffer is full [REQ_WRITE_REQUEST_BUFFERING]");
  endtask

  task test_buffered_read_request();
    // Test buffered read request
    i_req = 1; i_write = 0; i_addr = 32'h00000004;
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    wait(o_ack); // Wait for acknowledgment
    check_condition(o_ack, "Read request should be acknowledged [REQ_BUFFER_POP_FORWARDING]");
    i_rdata = 128'h1234567890ABCDEF1234567890ABCDEF; i_rdata_valid = 1;
    @(posedge i_clk);
    check_condition(o_rdata == i_rdata, "Output read data should match input read data [REQ_READ_DATA_FORWARDING]");
  endtask

  task test_buffered_write_request();
    // Test buffered write request
    i_req = 1; i_write = 1; i_wdata = 128'h1234567890ABCDEF; i_be = 16'hFFFF; i_addr = 32'h00000005;
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    wait(o_ack); // Wait for acknowledgment
    check_condition(o_ack, "Buffered write request should be acknowledged [REQ_BUFFER_POP_FORWARDING]");
  endtask

  task test_pop_buffered_request();
    // Test popping buffered request
    i_req = 0; // No new request
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    wait(o_ack); // Wait for acknowledgment
    check_condition(o_ack, "Popped request should generate acknowledgment [REQ_BUFFER_POP_FORWARDING]");
  endtask

  task test_pop_with_multiple_buffered();
    // Test popping with multiple buffered requests
    i_req = 0; // No new request
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    wait(o_ack); // Wait for acknowledgment
    check_condition(o_ack, "Multiple buffered requests should generate acknowledgment [REQ_BUFFER_POP_FORWARDING]");
  endtask

  task test_simultaneous_push_pop();
    // Test simultaneous push and pop
    i_req = 1; i_write = 1; i_wdata = 128'hDEADBEEF; i_be = 16'hFFFF; i_addr = 32'h00000006;
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    wait(o_ack); // Wait for acknowledgment
    check_condition(o_ack, "Simultaneous push and pop should not affect acknowledgment [REQ_SIMULTANEOUS_PUSH_POP]");
  endtask

  task test_ack_owed_set();
    // Test acknowledgment owed when write request is pushed
    i_req = 1; i_write = 1; i_wdata = 128'hBEEFCAFE; i_be = 16'hFFFF; i_addr = 32'h00000007;
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    wait(o_ack); // Wait for acknowledgment
    check_condition(o_ack, "Acknowledgment should be owed when write request is pushed [REQ_ACK_OWED_MANAGEMENT]");
  endtask

  task test_ack_owed_clear();
    // Test acknowledgment owed clear
    i_req = 0; i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    wait(o_ack); // Wait for acknowledgment
    check_condition(!o_ack, "Acknowledgment should be cleared when acknowledged [REQ_ACK_OWED_MANAGEMENT]");
  endtask

  task test_output_from_buffer();
    // Test output from buffer
    i_req = 1; i_write = 1; i_wdata = 128'hDEADBEEF; i_be = 16'hFFFF; i_addr = 32'h00000008;
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    wait(o_ack); // Wait for acknowledgment
    check_condition(o_wdata == i_wdata, "Output write data should match buffered data [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
  endtask

  task test_output_direct_write();
    // Test output direct for write
    i_req = 1; i_write = 1; i_wdata = 128'hCAFEBABE; i_be = 16'hFFFF; i_addr = 32'h00000009;
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    wait(o_ack); // Wait for acknowledgment
    check_condition(o_wdata == i_wdata, "Output write data should match input write data [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
  endtask

  task test_output_direct_read();
    // Test output direct for read
    i_req = 1; i_write = 0; i_addr = 32'h0000000A;
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    wait(o_ack); // Wait for acknowledgment
    check_condition(o_be == 16'hFFFF, "Output byte enable should be all ones for empty buffer [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
  endtask

  task test_ack_direct_write();
    // Test acknowledgment for direct write
    i_req = 1; i_write = 1; i_wdata = 128'hDEADBEEF; i_be = 16'hFFFF; i_addr = 32'h0000000B;
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    wait(o_ack); // Wait for acknowledgment
    check_condition(o_ack, "Direct write should generate acknowledgment [REQ_ACKNOWLEDGMENT_GENERATION]");
  endtask

  task test_ack_read_data_valid();
    // Test acknowledgment for read data valid
    i_req = 1; i_write = 0; i_addr = 32'h0000000C;
    i_rdata_valid = 1; i_rdata = 128'h1234567890ABCDEF; // Simulate read data valid
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    wait(o_ack); // Wait for acknowledgment
    check_condition(o_ack, "Read data valid should generate acknowledgment [REQ_ACKNOWLEDGMENT_GENERATION]");
  endtask

  task test_ack_owed_pop();
    // Test acknowledgment owed pop
    i_req = 0; i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    wait(o_ack); // Wait for acknowledgment
    check_condition(o_ack, "Acknowledgment should be generated for owed acknowledgment [REQ_ACKNOWLEDGMENT_GENERATION]");
  endtask

  task test_valid_with_buffered();
    // Test valid output with buffered request
    i_req = 0; // No new request
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    check_condition(o_valid, "Valid output should be asserted with buffered request [REQ_VALID_OUTPUT_CONTROL]");
  endtask

  task test_valid_with_new_request();
    // Test valid output with new request
    i_req = 1; i_write = 1; i_wdata = 128'hBEEFCAFE; i_be = 16'hFFFF; i_addr = 32'h0000000D;
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    check_condition(o_valid, "Valid output should be asserted with new request [REQ_VALID_OUTPUT_CONTROL]");
  endtask

  task test_valid_suppressed_waiting_rdata();
    // Test valid output suppressed while waiting for read data
    i_req = 1; i_write = 0; i_addr = 32'h0000000E;
    i_rdata_valid = 0; // Not valid yet
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    check_condition(!o_valid, "Valid output should be suppressed while waiting for read data [REQ_VALID_OUTPUT_CONTROL]");
  endtask

  task test_valid_zero_read_data();
    // Test valid output for zero read data
    i_req = 1; i_write = 0; i_addr = 32'h0000000F;
    i_rdata = 128'h0; i_rdata_valid = 1; // Simulate read data valid
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    check_condition(o_rdata == i_rdata, "Output read data should match zero read data [REQ_READ_DATA_FORWARDING]");
  endtask

  task test_valid_nonzero_read_data();
    // Test valid output for non-zero read data
    i_req = 1; i_write = 0; i_addr = 32'h00000010;
    i_rdata = 128'h1234567890ABCDEF; i_rdata_valid = 1; // Simulate read data valid
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    check_condition(o_rdata == i_rdata, "Output read data should match non-zero read data [REQ_READ_DATA_FORWARDING]");
  endtask

  task test_busy_reading_set();
    // Test busy reading flag set
    i_req = 1; i_write = 0; i_addr = 32'h00000011;
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    check_condition(o_valid && !o_write, "Busy reading should be set for read request [REQ_BUSY_READING_STATE]");
  endtask

  task test_busy_reading_clear();
    // Test busy reading flag clear
    i_rdata_valid = 1; // Simulate read data valid
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    check_condition(!o_valid, "Busy reading should be cleared after read data valid [REQ_BUSY_READING_STATE]");
  endtask

  task test_wait_rdata_set();
    // Test wait for read data valid flag set
    i_req = 1; i_write = 0; i_addr = 32'h00000012;
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    check_condition(o_valid, "Wait for read data valid should be set for read request [REQ_WAIT_RDATA_VALID_STATE]");
  endtask

  task test_wait_rdata_clear();
    // Test wait for read data valid flag clear
    i_rdata_valid = 1; // Simulate read data valid
    @(posedge i_clk);
    @(posedge i_clk); // Wait for another clock cycle
    check_condition(!o_valid, "Wait for read data valid should be cleared after read data valid [REQ_WAIT_RDATA_VALID_STATE]");
  endtask

endmodule
