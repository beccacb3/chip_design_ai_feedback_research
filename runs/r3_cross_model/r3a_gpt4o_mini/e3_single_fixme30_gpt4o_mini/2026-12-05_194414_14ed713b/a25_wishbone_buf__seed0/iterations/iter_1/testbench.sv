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

  // Instantiate the DUT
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

  // Task to check for acknowledgment
  task check_ack(input expected);
    if (o_ack !== expected) begin
      $fatal(1, "FAIL: Acknowledgment mismatch. Expected: %b, Got: %b", expected, o_ack);
    end
  endtask

  // Task to check for valid output
  task check_valid(input expected);
    if (o_valid !== expected) begin
      $fatal(1, "FAIL: Valid output mismatch. Expected: %b, Got: %b", expected, o_valid);
    end
  endtask

  // Task to check output data
  task check_output_data(input [DATA_WIDTH-1:0] expected_data);
    if (o_rdata !== expected_data) begin
      $fatal(1, "FAIL: Output data mismatch. Expected: %h, Got: %h", expected_data, o_rdata);
    end
  endtask

  // Task to send write request
  task send_write_request(input [DATA_WIDTH-1:0] data, input [BE_WIDTH-1:0] be, input [ADDR_WIDTH-1:0] addr);
    i_req = 1;
    i_write = 1;
    i_wdata = data;
    i_be = be;
    i_addr = addr;
    #10; // Wait for a clock cycle
    i_req = 0;
    #10; // Wait for a clock cycle
  endtask

  // Task to send read request
  task send_read_request(input [ADDR_WIDTH-1:0] addr);
    i_req = 1;
    i_write = 0;
    i_addr = addr;
    #10; // Wait for a clock cycle
    i_req = 0;
    #10; // Wait for a clock cycle
  endtask

  // Test cases
  task test_write_request_with_buffer_space();
    send_write_request(128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF, 16'hFFFF, 32'h00000001);
    check_ack(1);
  endtask

  task test_write_request_buffer_one_slot();
    send_write_request(128'hCAFEBABECAFEBABECAFEBABECAFEBABE, 16'hFFFF, 32'h00000002);
    check_ack(1);
  endtask

  task test_write_request_buffer_full();
    // Fill the buffer first
    send_write_request(128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEF, 16'hFFFF, 32'h00000003);
    send_write_request(128'hCAFEBABECAFEBABECAFEBABECAFEBABE, 16'hFFFF, 32'h00000004);
    send_write_request(128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF, 16'hFFFF, 32'h00000005); // Should not be acknowledged
    check_ack(0);
  endtask

  task test_buffered_read_request();
    send_read_request(32'h00000001);
    i_rdata = 128'h1234567890ABCDEF1234567890ABCDEF;
    i_rdata_valid = 1;
    #10; // Wait for a clock cycle
    check_output_data(128'h1234567890ABCDEF1234567890ABCDEF);
    check_ack(1);
  endtask

  task test_buffered_write_request();
    send_write_request(128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEF, 16'hFFFF, 32'h00000006);
    check_ack(1);
  endtask

  task test_pop_buffered_request();
    // Assume a buffered request exists
    i_accepted = 1;
    #10; // Wait for a clock cycle
    check_ack(1);
  endtask

  task test_pop_with_multiple_buffered();
    // Assume multiple buffered requests exist
    i_accepted = 1;
    #10; // Wait for a clock cycle
    check_ack(1);
  endtask

  task test_simultaneous_push_pop();
    // Simulate simultaneous push and pop
    send_write_request(128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF, 16'hFFFF, 32'h00000007);
    i_accepted = 1;
    #10; // Wait for a clock cycle
    check_ack(1);
  endtask

  task test_ack_owed_set();
    // Test acknowledgment owed
    send_write_request(128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEF, 16'hFFFF, 32'h00000008);
    check_ack(0); // Acknowledgment should not be asserted
  endtask

  task test_ack_owed_clear();
    // Clear acknowledgment owed
    i_accepted = 1;
    #10; // Wait for a clock cycle
    check_ack(1);
  endtask

  task test_output_from_buffer();
    // Check output from buffer
    send_write_request(128'hCAFEBABECAFEBABECAFEBABECAFEBABE, 16'hFFFF, 32'h00000009);
    check_output_data(128'hCAFEBABECAFEBABECAFEBABECAFEBABE);
  endtask

  task test_output_direct_write();
    // Check direct write output
    send_write_request(128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF, 16'hFFFF, 32'h0000000A);
    check_output_data(128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF);
  endtask

  task test_output_direct_read();
    // Check direct read output
    send_read_request(32'h0000000B);
    check_output_data(128'hFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF); // Assuming no data
  endtask

  task test_ack_direct_write();
    // Check acknowledgment for direct write
    send_write_request(128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEF, 16'hFFFF, 32'h0000000C);
    #10; // Wait for acknowledgment processing
    check_ack(1);
  endtask

  task test_ack_read_data_valid();
    // Check acknowledgment for read data valid
    send_read_request(32'h0000000D);
    i_rdata = 128'h1234567890ABCDEF1234567890ABCDEF;
    i_rdata_valid = 1;
    #10; // Wait for a clock cycle
    check_ack(1);
  endtask

  task test_ack_owed_pop();
    // Check acknowledgment owed on pop
    i_accepted = 1;
    #10; // Wait for a clock cycle
    check_ack(1);
  endtask

  task test_valid_with_buffered();
    // Check valid output with buffered request
    send_write_request(128'hCAFEBABECAFEBABECAFEBABECAFEBABE, 16'hFFFF, 32'h0000000E);
    check_valid(1);
  endtask

  task test_valid_with_new_request();
    // Check valid output with new request
    send_write_request(128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF, 16'hFFFF, 32'h0000000F);
    check_valid(1);
  endtask

  task test_valid_suppressed_waiting_rdata();
    // Check valid output suppressed while waiting for read data
    send_read_request(32'h00000010);
    check_valid(0); // Should be suppressed
  endtask

  task test_valid_zero_read_data();
    // Check valid output for zero read data
    send_read_request(32'h00000011);
    i_rdata = 128'h00000000000000000000000000000000;
    i_rdata_valid = 1;
    #10; // Wait for a clock cycle
    check_valid(1);
  endtask

  task test_valid_nonzero_read_data();
    // Check valid output for non-zero read data
    send_read_request(32'h00000012);
    i_rdata = 128'h1234567890ABCDEF1234567890ABCDEF;
    i_rdata_valid = 1;
    #10; // Wait for a clock cycle
    check_valid(1);
  endtask

  task test_busy_reading_set();
    // Check busy reading state set
    send_read_request(32'h00000013);
    check_valid(1);
  endtask

  task test_busy_reading_clear();
    // Check busy reading state clear
    i_rdata_valid = 1;
    #10; // Wait for a clock cycle
    check_valid(0);
  endtask

  task test_wait_rdata_set();
    // Check wait for read data valid state set
    send_read_request(32'h00000014);
    check_valid(0); // Should be suppressed
  endtask

  task test_wait_rdata_clear();
    // Check wait for read data valid state clear
    i_rdata_valid = 1;
    #10; // Wait for a clock cycle
    check_valid(1);
  endtask

endmodule
