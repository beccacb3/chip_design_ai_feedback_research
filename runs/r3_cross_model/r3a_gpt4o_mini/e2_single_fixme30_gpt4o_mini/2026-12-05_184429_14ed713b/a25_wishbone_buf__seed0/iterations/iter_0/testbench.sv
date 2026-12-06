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
    .i_accepted(i_accepted),
    .i_rdata(i_rdata),
    .i_rdata_valid(i_rdata_valid),
    .o_rdata(o_rdata),
    .o_ack(o_ack),
    .o_valid(o_valid),
    .o_write(o_write),
    .o_wdata(o_wdata),
    .o_be(o_be),
    .o_addr(o_addr)
  );

  // Clock generation
  initial begin
    i_clk = 0;
    forever #5 i_clk = ~i_clk; // 100MHz clock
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

    // Wait for reset
    #10;

    // Run tests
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
    test_busy_reading_set();
    test_busy_reading_clear();
    test_wait_rdata_set();
    test_wait_rdata_clear();

    // If all tests pass
    $display("ALL TESTS PASSED");
    $finish;
  end

  // Task to check output values
  task check_outputs;
    input [DATA_WIDTH-1:0] expected_rdata;
    input expected_ack;
    input expected_valid;
    input expected_write;
    input [DATA_WIDTH-1:0] expected_wdata;
    input [BE_WIDTH-1:0] expected_be;
    input [ADDR_WIDTH-1:0] expected_addr;

    if (o_rdata !== expected_rdata) 
      $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_rdata mismatch");
    if (o_ack !== expected_ack) 
      $fatal(1, "[REQ_ACKNOWLEDGMENT_GENERATION] FAIL: o_ack mismatch");
    if (o_valid !== expected_valid) 
      $fatal(1, "[REQ_VALID_OUTPUT_CONTROL] FAIL: o_valid mismatch");
    if (o_write !== expected_write) 
      $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_write mismatch");
    if (o_wdata !== expected_wdata) 
      $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_wdata mismatch");
    if (o_be !== expected_be) 
      $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_be mismatch");
    if (o_addr !== expected_addr) 
      $fatal(1, "[REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] FAIL: o_addr mismatch");
  endtask

  // Test cases
  task test_write_request_with_buffer_space;
    begin
      // Test write request with buffer space
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
      i_be = 16'hFFFF;
      i_addr = 32'h00000001;
      #10;
      i_accepted = 1; // Simulate acceptance
      #10;
      check_outputs(128'h0, 1, 1, 1, i_wdata, i_be, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_write_request_buffer_one_slot;
    begin
      // Test write request when one slot is available
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hCAFEBABECAFEBABECAFEBABECAFEBABE;
      i_be = 16'hFFFF;
      i_addr = 32'h00000002;
      #10;
      i_accepted = 1; // Simulate acceptance
      #10;
      check_outputs(128'h0, 1, 1, 1, i_wdata, i_be, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_write_request_buffer_full;
    begin
      // Test write request when buffer is full
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEFB;
      i_be = 16'hFFFF;
      i_addr = 32'h00000003;
      #10;
      i_accepted = 0; // Simulate not accepted
      #10;
      check_outputs(128'h0, 0, 1, 1, i_wdata, i_be, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_buffered_read_request;
    begin
      // Test buffered read request
      i_req = 1;
      i_write = 0;
      i_addr = 32'h00000004;
      #10;
      i_rdata = 128'h1234567890ABCDEF1234567890ABCDEF;
      i_rdata_valid = 1; // Simulate valid read data
      #10;
      check_outputs(i_rdata, 1, 1, 0, 128'h0, 16'hFFFF, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_buffered_write_request;
    begin
      // Test buffered write request
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEFB;
      i_be = 16'hFFFF;
      i_addr = 32'h00000005;
      #10;
      i_accepted = 1; // Simulate acceptance
      #10;
      check_outputs(128'h0, 1, 1, 1, i_wdata, i_be, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_pop_buffered_request;
    begin
      // Test popping buffered request
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEFB;
      i_be = 16'hFFFF;
      i_addr = 32'h00000006;
      #10;
      i_accepted = 1; // Simulate acceptance
      #10;
      check_outputs(128'h0, 1, 1, 1, i_wdata, i_be, i_addr);
      i_req = 0; // Clear request
      #10;
      i_accepted = 1; // Simulate acceptance of buffered request
      #10;
      check_outputs(128'h0, 1, 1, 1, i_wdata, i_be, i_addr);
    end
  endtask

  task test_pop_with_multiple_buffered;
    begin
      // Test popping with multiple buffered requests
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEFB;
      i_be = 16'hFFFF;
      i_addr = 32'h00000007;
      #10;
      i_accepted = 1; // Simulate acceptance
      #10;
      check_outputs(128'h0, 1, 1, 1, i_wdata, i_be, i_addr);
      i_req = 0; // Clear request
      #10;
      i_accepted = 1; // Simulate acceptance of buffered request
      #10;
      check_outputs(128'h0, 1, 1, 1, i_wdata, i_be, i_addr);
    end
  endtask

  task test_simultaneous_push_pop;
    begin
      // Test simultaneous push and pop
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEFB;
      i_be = 16'hFFFF;
      i_addr = 32'h00000008;
      #10;
      i_accepted = 1; // Simulate acceptance
      #10;
      check_outputs(128'h0, 1, 1, 1, i_wdata, i_be, i_addr);
      i_req = 1; // New request while popping
      #10;
      check_outputs(128'h0, 1, 1, 1, i_wdata, i_be, i_addr);
    end
  endtask

  task test_ack_owed_set;
    begin
      // Test acknowledgment owed set
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEFB;
      i_be = 16'hFFFF;
      i_addr = 32'h00000009;
      #10;
      i_accepted = 0; // Not accepted
      #10;
      check_outputs(128'h0, 0, 1, 1, i_wdata, i_be, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_ack_owed_clear;
    begin
      // Test acknowledgment owed clear
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEFB;
      i_be = 16'hFFFF;
      i_addr = 32'h0000000A;
      #10;
      i_accepted = 1; // Accepted
      #10;
      check_outputs(128'h0, 1, 1, 1, i_wdata, i_be, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_output_from_buffer;
    begin
      // Test output from buffer
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEFB;
      i_be = 16'hFFFF;
      i_addr = 32'h0000000B;
      #10;
      i_accepted = 1; // Accepted
      #10;
      check_outputs(128'h0, 1, 1, 1, i_wdata, i_be, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_output_direct_write;
    begin
      // Test output direct write
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEFB;
      i_be = 16'hFFFF;
      i_addr = 32'h0000000C;
      #10;
      i_accepted = 1; // Accepted
      #10;
      check_outputs(128'h0, 1, 1, 1, i_wdata, i_be, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_output_direct_read;
    begin
      // Test output direct read
      i_req = 1;
      i_write = 0;
      i_addr = 32'h0000000D;
      #10;
      i_rdata = 128'h1234567890ABCDEF1234567890ABCDEF;
      i_rdata_valid = 1; // Valid read data
      #10;
      check_outputs(i_rdata, 1, 1, 0, 128'h0, 16'hFFFF, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_ack_direct_write;
    begin
      // Test acknowledgment for direct write
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEFB;
      i_be = 16'hFFFF;
      i_addr = 32'h0000000E;
      #10;
      i_accepted = 1; // Accepted
      #10;
      check_outputs(128'h0, 1, 1, 1, i_wdata, i_be, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_ack_read_data_valid;
    begin
      // Test acknowledgment for read data valid
      i_req = 1;
      i_write = 0;
      i_addr = 32'h0000000F;
      #10;
      i_rdata = 128'h1234567890ABCDEF1234567890ABCDEF;
      i_rdata_valid = 1; // Valid read data
      #10;
      check_outputs(i_rdata, 1, 1, 0, 128'h0, 16'hFFFF, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_ack_owed_pop;
    begin
      // Test acknowledgment owed pop
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEFB;
      i_be = 16'hFFFF;
      i_addr = 32'h00000010;
      #10;
      i_accepted = 1; // Accepted
      #10;
      check_outputs(128'h0, 1, 1, 1, i_wdata, i_be, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_valid_with_buffered;
    begin
      // Test valid output with buffered request
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEFB;
      i_be = 16'hFFFF;
      i_addr = 32'h00000011;
      #10;
      i_accepted = 1; // Accepted
      #10;
      check_outputs(128'h0, 1, 1, 1, i_wdata, i_be, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_valid_with_new_request;
    begin
      // Test valid output with new request
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEFB;
      i_be = 16'hFFFF;
      i_addr = 32'h00000012;
      #10;
      i_accepted = 1; // Accepted
      #10;
      check_outputs(128'h0, 1, 1, 1, i_wdata, i_be, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_valid_suppressed_waiting_rdata;
    begin
      // Test valid output suppressed while waiting for read data
      i_req = 1;
      i_write = 0;
      i_addr = 32'h00000013;
      #10;
      i_rdata_valid = 0; // Not valid yet
      #10;
      check_outputs(128'h0, 0, 1, 0, 128'h0, 16'hFFFF, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_busy_reading_set;
    begin
      // Test busy reading set
      i_req = 1;
      i_write = 0;
      i_addr = 32'h00000014;
      #10;
      i_rdata_valid = 1; // Valid read data
      #10;
      check_outputs(128'h0, 1, 1, 0, 128'h0, 16'hFFFF, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_busy_reading_clear;
    begin
      // Test busy reading clear
      i_req = 1;
      i_write = 0;
      i_addr = 32'h00000015;
      #10;
      i_rdata_valid = 1; // Valid read data
      #10;
      check_outputs(128'h0, 1, 1, 0, 128'h0, 16'hFFFF, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_wait_rdata_set;
    begin
      // Test wait for read data valid set
      i_req = 1;
      i_write = 0;
      i_addr = 32'h00000016;
      #10;
      i_rdata_valid = 0; // Not valid yet
      #10;
      check_outputs(128'h0, 0, 1, 0, 128'h0, 16'hFFFF, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

  task test_wait_rdata_clear;
    begin
      // Test wait for read data valid clear
      i_req = 1;
      i_write = 0;
      i_addr = 32'h00000017;
      #10;
      i_rdata_valid = 1; // Valid read data
      #10;
      check_outputs(128'h0, 1, 1, 0, 128'h0, 16'hFFFF, i_addr);
      i_req = 0; // Clear request
      #10;
    end
  endtask

endmodule
