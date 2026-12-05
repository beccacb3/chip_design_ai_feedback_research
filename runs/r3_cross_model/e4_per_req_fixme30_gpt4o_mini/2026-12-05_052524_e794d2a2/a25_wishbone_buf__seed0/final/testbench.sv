`timescale 1ns/1ps

// ===== Requirement Group: REQ_WRITE_REQUEST_BUFFERING =====
module tb_REQ_WRITE_REQUEST_BUFFERING;
    reg __req_done = 1'b0;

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

    // Test scenarios
    test_write_request_with_buffer_space();
    test_write_request_buffer_one_slot();
    test_write_request_buffer_full();
    test_buffered_read_request();
    test_buffered_write_request();

    $display("PASS: [REQ_WRITE_REQUEST_BUFFERING]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test write request with buffer space
  task test_write_request_with_buffer_space();
    // Prepare write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000001;

    // Wait for DUT to process
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Clear acceptance

    // Wait for acknowledgment
    @(posedge i_clk); // Wait for one more clock cycle

    // Check outputs
    if (!o_ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Write request not acknowledged."); end
    if (o_write !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Output write signal incorrect."); end
    if (o_wdata !== i_wdata) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Output write data mismatch."); end
    if (o_be !== i_be) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Output byte enable mismatch."); end
    if (o_addr !== i_addr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Output address mismatch."); end
  endtask

  // Task to test write request with one slot buffered
  task test_write_request_buffer_one_slot();
    // Prepare another write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hBEEFCAFEDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000002;

    // Wait for DUT to process
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Clear acceptance

    // Wait for acknowledgment
    @(posedge i_clk); // Wait for one more clock cycle

    // Check outputs
    if (!o_ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Second write request not acknowledged."); end
    if (o_write !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Output write signal incorrect."); end
    if (o_wdata !== i_wdata) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Output write data mismatch."); end
    if (o_be !== i_be) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Output byte enable mismatch."); end
    if (o_addr !== i_addr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Output address mismatch."); end
  endtask

  // Task to test write request when buffer is full
  task test_write_request_buffer_full();
    // Prepare write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'h1234567890ABCDEF1234567890ABCDEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000003;

    // Wait for DUT to process
    @(posedge i_clk);
    i_accepted = 0; // Simulate that the buffer is full
    @(posedge i_clk);

    // Check outputs
    if (o_ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Write request acknowledged when buffer is full."); end
  endtask

  // Task to test buffered read request
  task test_buffered_read_request();
    // Prepare read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'h00000004;

    // Wait for DUT to process
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Clear acceptance

    // Simulate read data valid
    i_rdata = 128'hCAFEBABECAFEBABECAFEBABECAFEBABE;
    i_rdata_valid = 1;

    // Wait for DUT to process read data
    @(posedge i_clk);
    i_rdata_valid = 0; // Clear read data valid

    // Check outputs
    if (o_valid !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read data not valid."); end
    if (o_rdata !== i_rdata) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Read data mismatch."); end
  endtask

  // Task to test buffered write request
  task test_buffered_write_request();
    // Prepare write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADCAFEDEADCAFEDEADCAFEDEADCAFE;
    i_be = 16'hFFFF;
    i_addr = 32'h00000005;

    // Wait for DUT to process
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Clear acceptance

    // Wait for acknowledgment
    @(posedge i_clk); // Wait for one more clock cycle

    // Check outputs
    if (!o_ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Buffered write request not acknowledged."); end
    if (o_write !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Output write signal incorrect."); end
    if (o_wdata !== i_wdata) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Output write data mismatch."); end
    if (o_be !== i_be) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Output byte enable mismatch."); end
    if (o_addr !== i_addr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_REQUEST_BUFFERING] Output address mismatch."); end
  endtask

endmodule

// ===== Requirement Group: REQ_BUFFER_POP_FORWARDING =====
module tb_REQ_BUFFER_POP_FORWARDING;
    reg __req_done = 1'b0;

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
    forever #5 i_clk = ~i_clk; // 10 time units clock period
  end

  // Test procedure
  initial begin
    // Initialize signals
    i_req = 0;
    i_write = 0;
    i_wdata = 0;
    i_be = 0;
    i_addr = 0;
    i_accepted = 0;
    i_rdata = 0;
    i_rdata_valid = 0;

    // Test pop_buffered_request
    // Step 1: Write a request to the buffer
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000001;
    @(posedge i_clk);
    i_req = 0; // Clear request

    // Step 2: Simulate acceptance of the request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 3: Check if the request is buffered
    if (o_valid !== 1 || o_write !== 1 || o_wdata !== i_wdata || o_be !== i_be || o_addr !== i_addr) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_buffered_request: Output mismatch after buffering."); end
    end

    // Step 4: Simulate acknowledgment of the buffered request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 5: Wait for a clock cycle to allow DUT to process acknowledgment
    @(posedge i_clk);
    
    // Step 6: Check acknowledgment
    if (o_ack !== 1) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_buffered_request: Acknowledgment not received."); end
    end

    // Step 7: Check if the buffer is now empty
    @(posedge i_clk);
    if (o_valid !== 0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_buffered_request: Buffer not empty after acknowledgment."); end
    end

    // Test pop_with_multiple_buffered
    // Step 1: Write two requests to the buffer
    for (int i = 0; i < 2; i++) begin
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF + i;
      i_be = 16'hFFFF;
      i_addr = 32'h00000001 + i;
      @(posedge i_clk);
      i_req = 0; // Clear request
      @(posedge i_clk);
    end

    // Step 2: Simulate acceptance of the first request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 3: Check if the first request is buffered
    if (o_valid !== 1 || o_write !== 1 || o_wdata !== 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF || o_be !== 16'hFFFF || o_addr !== 32'h00000001) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered: First output mismatch."); end
    end

    // Step 4: Acknowledge the first request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 5: Wait for a clock cycle to allow DUT to process acknowledgment
    @(posedge i_clk);
    
    // Step 6: Check acknowledgment for the first request
    if (o_ack !== 1) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered: Acknowledgment not received for first request."); end
    end

    // Step 7: Check if the second request is now valid
    @(posedge i_clk);
    if (o_valid !== 1 || o_write !== 1 || o_wdata !== 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF + 1 || o_be !== 16'hFFFF || o_addr !== 32'h00000002) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered: Second output mismatch."); end
    end

    // Step 8: Acknowledge the second request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 9: Wait for a clock cycle to allow DUT to process acknowledgment
    @(posedge i_clk);
    
    // Step 10: Check acknowledgment for the second request
    if (o_ack !== 1) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered: Acknowledgment not received for second request."); end
    end

    // Step 11: Ensure buffer is empty after processing both requests
    @(posedge i_clk);
    if (o_valid !== 0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered: Buffer not empty after processing all requests."); end
    end

    // All tests passed
    $display("PASS: [REQ_BUFFER_POP_FORWARDING]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_SIMULTANEOUS_PUSH_POP =====
module tb_REQ_SIMULTANEOUS_PUSH_POP;
    reg __req_done = 1'b0;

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

    // Wait for the DUT to stabilize
    @(posedge i_clk);

    // Scenario: Simultaneous push and pop
    // Push a write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000001;
    @(posedge i_clk);
    
    // Simulate acceptance of the request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Wait for acknowledgment of the first request
    @(posedge i_clk);
    if (!o_ack) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] First request not acknowledged."); end
    end

    // Now pop the request while pushing another
    // Push another write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hBEEFDEADBEEFDEADBEEFDEADBEEFDEAD;
    i_be = 16'hFFFF;
    i_addr = 32'h00000002;
    @(posedge i_clk);

    // Simulate acceptance of the first request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Wait for acknowledgment of the second request
    @(posedge i_clk);
    if (!o_ack) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Second request not acknowledged."); end
    end

    // Check the buffer used count remains unchanged
    // Assuming the DUT has a way to check the buffer used count
    // This is a placeholder for the actual check
    // Replace with actual signal or method to check buffer used count
    // For example, if the DUT has a signal `buffer_used_count`
    // if (dut.buffer_used_count != 1) begin
    //   begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Buffer used count should remain unchanged."); end
    // end

    // Finalize the test
    $display("PASS: [REQ_SIMULTANEOUS_PUSH_POP]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_ACK_OWED_MANAGEMENT =====
module tb_REQ_ACK_OWED_MANAGEMENT;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg i_clk;
    reg i_req;
    reg i_write;
    reg [127:0] i_wdata;
    reg [15:0] i_be;
    reg [31:0] i_addr;
    reg i_accepted;
    reg [127:0] i_rdata;
    reg i_rdata_valid;

    wire [127:0] o_rdata;
    wire o_ack;
    wire o_valid;
    wire o_write;
    wire [127:0] o_wdata;
    wire [15:0] o_be;
    wire [31:0] o_addr;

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
        forever #(CLK_PERIOD / 2) i_clk = ~i_clk;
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

        // Test case 1: ack_owed_set
        // Send a write request
        @(posedge i_clk);
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
        i_be = 16'hFFFF;
        i_addr = 32'h00000001;
        @(posedge i_clk);
        i_req = 0; // Release request

        // Wait for acknowledgment to be asserted
        repeat (5) @(posedge i_clk);
        if (!o_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_set failed, ack not asserted after write request."); end
        end

        // Test case 2: ack_owed_clear
        // Acknowledge the previous write
        @(posedge i_clk);
        i_accepted = 1; // Simulate acknowledgment from the bus
        @(posedge i_clk);
        i_accepted = 0; // Release acknowledgment

        // Wait for acknowledgment to be cleared
        repeat (5) @(posedge i_clk);
        if (o_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACK_OWED_MANAGEMENT] ack_owed_clear failed, ack still asserted after acknowledgment."); end
        end

        // Final check to ensure all tests passed
        $display("PASS: [REQ_ACK_OWED_MANAGEMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT =====
module tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT;
    reg __req_done = 1'b0;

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

    // Test output from buffer
    test_output_from_buffer();

    // Test output direct write
    test_output_direct_write();

    // Test output direct read
    test_output_direct_read();

    // If all tests pass
    $display("PASS: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test output from buffer
  task test_output_from_buffer;
    begin
      // Write request to buffer
      i_req = 1;
      i_write = 1;
      i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
      i_be = 16'hFFFF;
      i_addr = 32'h00000001;
      #10; // Wait for a clock edge
      i_accepted = 1; // Simulate acceptance
      #10; // Wait for a clock edge
      i_accepted = 0; // Clear acceptance

      // Second write request
      i_req = 1;
      i_wdata = 128'hBEEFDEADBEEFDEADBEEFDEADBEEFDEAD;
      i_addr = 32'h00000002;
      #10; // Wait for a clock edge
      i_accepted = 1; // Simulate acceptance
      #10; // Wait for a clock edge
      i_accepted = 0; // Clear acceptance

      // Read request
      i_req = 1;
      i_write = 0; // Read
      i_addr = 32'h00000001;
      #10; // Wait for a clock edge
      i_rdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF; // Simulate read data
      i_rdata_valid = 1; // Indicate read data is valid
      #10; // Wait for a clock edge
      i_rdata_valid = 0; // Clear read data valid

      // Check outputs after sufficient delay
      #10; // Wait for outputs to settle
      if (o_rdata !== 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Output from buffer mismatch"); end
      if (o_write !== 0) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Write flag should be 0 for read"); end
      if (o_addr !== 32'h00000001) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Address mismatch for read"); end
      if (o_be !== 16'hFFFF) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Byte enable should be all ones for read"); end
    end
  endtask

  // Task to test output direct write
  task test_output_direct_write;
    begin
      // Prepare for direct write
      i_req = 1;
      i_write = 1; // Write
      i_wdata = 128'hCAFEBABECAFEBABECAFEBABECAFEBABE;
      i_be = 16'hFFFF;
      i_addr = 32'h00000003;
      #10; // Wait for a clock edge
      i_accepted = 1; // Simulate acceptance
      #10; // Wait for a clock edge
      i_accepted = 0; // Clear acceptance

      // Check outputs
      #10; // Wait for outputs to settle
      if (o_rdata !== 128'h0) // Expecting no read data for write
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Unexpected read data during write"); end
      if (o_write !== 1) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Write flag should be 1 for write"); end
      if (o_addr !== 32'h00000003) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Address mismatch for write"); end
      if (o_be !== 16'hFFFF) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Byte enable mismatch for write"); end
      if (o_wdata !== 128'hCAFEBABECAFEBABECAFEBABECAFEBABE) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Write data mismatch"); end
    end
  endtask

  // Task to test output direct read
  task test_output_direct_read;
    begin
      // Prepare for direct read
      i_req = 1;
      i_write = 0; // Read
      i_addr = 32'h00000004;
      #10; // Wait for a clock edge
      i_rdata = 128'hBADC0FFEEDFACE; // Simulate read data
      i_rdata_valid = 1; // Indicate read data is valid
      #10; // Wait for a clock edge
      i_rdata_valid = 0; // Clear read data valid

      // Check outputs
      #10; // Wait for outputs to settle
      if (o_rdata !== 128'hBADC0FFEEDFACE) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Output read data mismatch"); end
      if (o_write !== 0) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Write flag should be 0 for read"); end
      if (o_addr !== 32'h00000004) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Address mismatch for read"); end
      if (o_be !== 16'hFFFF) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Byte enable should be all ones for read"); end
    end
  endtask

endmodule

// ===== Requirement Group: REQ_ACKNOWLEDGMENT_GENERATION =====
module tb_REQ_ACKNOWLEDGMENT_GENERATION;
    reg __req_done = 1'b0;

  // Parameters
  localparam ADDR_WIDTH = 32;
  localparam DATA_WIDTH = 128;
  localparam BE_WIDTH = 16;

  // DUT signals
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
    .o_rdata(o_rdata),
    .o_ack(o_ack),
    .o_valid(o_valid),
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

    // Test 1: Acknowledge direct write
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000001;
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk); // Wait for DUT to process
    i_accepted = 0; // Reset acceptance
    @(posedge i_clk); // Wait for next clock cycle
    if (!o_ack) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write not asserted"); end
    end

    // Test 2: Acknowledge read data valid
    @(posedge i_clk);
    i_req = 1;
    i_write = 0;
    i_addr = 32'h00000002;
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk); // Wait for DUT to process
    i_rdata_valid = 1; // Simulate valid read data
    i_rdata = 128'hCAFEBABECAFEBABECAFEBABECAFEBABE;
    @(posedge i_clk);
    i_rdata_valid = 0; // Reset read data valid
    @(posedge i_clk); // Wait for next clock cycle
    if (!o_ack) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid not asserted"); end
    end

    // Test 3: Acknowledge owed pop
    @(posedge i_clk);
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000003;
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk); // Wait for DUT to process
    i_accepted = 0; // Reset acceptance
    // Simulate pop of the previous write
    @(posedge i_clk);
    if (!o_ack) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop not asserted"); end
    end

    // End of tests
    $display("PASS: [REQ_ACKNOWLEDGMENT_GENERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_VALID_OUTPUT_CONTROL =====
module tb_REQ_VALID_OUTPUT_CONTROL;
    reg __req_done = 1'b0;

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

    // Wait for a few clock cycles
    @(posedge i_clk);

    // Test case 1: Valid output with buffered request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000001;
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Reset acceptance

    // Check if o_valid is asserted
    if (!o_valid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid output not asserted with buffered request"); end
    end

    // Test case 2: Valid output with new request
    i_req = 1;
    i_write = 0;
    i_addr = 32'h00000002;
    @(posedge i_clk);
    i_rdata_valid = 1; // Simulate valid read data
    i_rdata = 128'hCAFEBABECAFEBABECAFEBABECAFEBABE;
    @(posedge i_clk);
    i_rdata_valid = 0; // Reset read data valid

    // Check if o_valid is asserted
    if (!o_valid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid output not asserted with new request"); end
    end

    // Test case 3: Valid output suppressed while waiting for read data
    i_req = 1; // Assert read request
    i_write = 0;
    i_addr = 32'h00000003;
    @(posedge i_clk);
    // Wait for one clock cycle to allow DUT to process the request
    @(posedge i_clk);
    // Check if o_valid is not asserted
    if (o_valid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid output asserted while waiting for read data"); end
    end

    // Now simulate valid read data
    @(posedge i_clk);
    i_rdata_valid = 1; // Now valid
    @(posedge i_clk);
    
    // Check if o_valid is asserted again
    if (!o_valid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid output not asserted after read data becomes valid"); end
    end

    // End of tests
    $display("PASS: [REQ_VALID_OUTPUT_CONTROL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_READ_DATA_FORWARDING =====
module tb_REQ_READ_DATA_FORWARDING;
    reg __req_done = 1'b0;

  // Parameters
  localparam DATA_WIDTH = 128;
  localparam ADDR_WIDTH = 32;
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

    // Test valid zero read data
    perform_read_test(32'h0000_0000, 128'h0000_0000_0000_0000_0000_0000_0000_0000, 1);

    // Test valid non-zero read data
    perform_read_test(32'h0000_0001, 128'hDEAD_BEEF_DEAD_BEEF_DEAD_BEEF_DEAD_BEEF, 1);

    // End of tests
    $display("PASS: [REQ_READ_DATA_FORWARDING]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to perform read test
  task perform_read_test(input logic [ADDR_WIDTH-1:0] addr, input logic [DATA_WIDTH-1:0] expected_data, input logic valid);
    begin
      // Setup read request
      i_addr = addr;
      i_req = 1;
      i_write = 0; // Read operation
      i_accepted = 1; // Simulate that the request is accepted

      // Wait for the DUT to process the request
      @(posedge i_clk);
      i_req = 0; // Deassert request

      // Wait for one clock cycle before asserting read data valid
      @(posedge i_clk);
      i_rdata = expected_data;
      i_rdata_valid = 1; // Assert read data valid

      // Wait for the DUT to process the read data
      @(posedge i_clk);
      i_rdata_valid = 0; // Deassert read data valid

      // Check if the output read data matches expected data
      if (o_rdata !== expected_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] Expected o_rdata = %h, got %h", expected_data, o_rdata); end
      end

      // Check if acknowledgment is asserted
      if (!o_ack) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] o_ack should be asserted after read operation"); end
      end

      // Check if valid signal is asserted
      if (!o_valid) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] o_valid should be asserted after read operation"); end
      end
    end
  endtask

endmodule

// ===== Requirement Group: REQ_BUSY_READING_STATE =====
module tb_REQ_BUSY_READING_STATE;
    reg __req_done = 1'b0;

  // Parameters
  localparam CLK_PERIOD = 10;

  // DUT Signals
  reg         i_clk;
  reg         i_req;
  reg         i_write;
  reg [127:0] i_wdata;
  reg [15:0]  i_be;
  reg [31:0]  i_addr;
  reg         i_accepted;
  reg [127:0] i_rdata;
  reg         i_rdata_valid;
  
  wire [127:0] o_rdata;
  wire        o_ack;
  wire        o_valid;
  wire        o_write;
  wire [127:0] o_wdata;
  wire [15:0]  o_be;
  wire [31:0]  o_addr;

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
    forever #(CLK_PERIOD / 2) i_clk = ~i_clk;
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

    // Test busy reading set
    @(posedge i_clk);
    i_req = 1;          // Issue a read request
    i_write = 0;        // Indicate it's a read
    i_addr = 32'h0000;  // Address for read
    @(posedge i_clk);

    // Wait for acknowledgment
    wait(o_ack);
    @(posedge i_clk); // Wait for next clock cycle

    // Check if o_valid is high after read request
    if (!o_valid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid should be high after read request."); end
    end

    // Simulate read data valid
    @(posedge i_clk);
    i_rdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF; // Sample read data
    i_rdata_valid = 1; // Indicate read data is valid
    @(posedge i_clk);
    i_rdata_valid = 0; // Clear valid signal

    // Allow time for DUT to process the valid read data
    @(posedge i_clk);
    @(posedge i_clk); // Additional clock cycle for processing

    // Check busy_reading is cleared
    if (o_valid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid should be low after read data is valid."); end
    end

    // Final check for acknowledgment
    if (!o_ack) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Read transaction not acknowledged after data valid."); end
    end

    // End of tests
    $display("PASS: [REQ_BUSY_READING_STATE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_WAIT_RDATA_VALID_STATE =====
module tb_REQ_WAIT_RDATA_VALID_STATE;
    reg __req_done = 1'b0;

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

    // Wait for the DUT to stabilize
    @(posedge i_clk);

    // Test case: Wait for read data valid flag to be set
    // Issue a read request
    i_req = 1;
    i_write = 0;
    i_addr = 32'h0000_0001; // Example address
    @(posedge i_clk);
    
    // Check if the DUT acknowledges the request
    if (!o_valid) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] o_valid should be high after read request."); end
    end

    // Simulate the bus accepting the request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Wait for one clock cycle to allow DUT to process the acknowledgment
    @(posedge i_clk);

    // Check if wait_rdata_valid is set
    if (!dut.wait_rdata_valid_r) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_valid_r should be set after read request accepted."); end
    end

    // Simulate valid read data coming back
    i_rdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF; // Example data
    i_rdata_valid = 1;
    @(posedge i_clk);
    
    // Wait for one clock cycle to allow DUT to process the read data
    @(posedge i_clk);
    
    // Check if wait_rdata_valid is cleared
    if (dut.wait_rdata_valid_r) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] wait_rdata_valid_r should be cleared after read data valid."); end
    end

    // Check if output data is correct
    if (o_rdata !== i_rdata) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WAIT_RDATA_VALID_STATE] Output data does not match expected read data."); end
    end

    // Finalize test
    $display("PASS: [REQ_WAIT_RDATA_VALID_STATE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module a25_wishbone_buf_combined_tb;
    tb_REQ_WRITE_REQUEST_BUFFERING u_REQ_WRITE_REQUEST_BUFFERING();
    tb_REQ_BUFFER_POP_FORWARDING u_REQ_BUFFER_POP_FORWARDING();
    tb_REQ_SIMULTANEOUS_PUSH_POP u_REQ_SIMULTANEOUS_PUSH_POP();
    tb_REQ_ACK_OWED_MANAGEMENT u_REQ_ACK_OWED_MANAGEMENT();
    tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT u_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT();
    tb_REQ_ACKNOWLEDGMENT_GENERATION u_REQ_ACKNOWLEDGMENT_GENERATION();
    tb_REQ_VALID_OUTPUT_CONTROL u_REQ_VALID_OUTPUT_CONTROL();
    tb_REQ_READ_DATA_FORWARDING u_REQ_READ_DATA_FORWARDING();
    tb_REQ_BUSY_READING_STATE u_REQ_BUSY_READING_STATE();
    tb_REQ_WAIT_RDATA_VALID_STATE u_REQ_WAIT_RDATA_VALID_STATE();

    initial begin
        wait (u_REQ_WRITE_REQUEST_BUFFERING.__req_done && u_REQ_BUFFER_POP_FORWARDING.__req_done && u_REQ_SIMULTANEOUS_PUSH_POP.__req_done && u_REQ_ACK_OWED_MANAGEMENT.__req_done && u_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT.__req_done && u_REQ_ACKNOWLEDGMENT_GENERATION.__req_done && u_REQ_VALID_OUTPUT_CONTROL.__req_done && u_REQ_READ_DATA_FORWARDING.__req_done && u_REQ_BUSY_READING_STATE.__req_done && u_REQ_WAIT_RDATA_VALID_STATE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
