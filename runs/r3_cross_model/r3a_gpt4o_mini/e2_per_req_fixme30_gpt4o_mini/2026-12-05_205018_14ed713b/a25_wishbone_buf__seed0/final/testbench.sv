`timescale 1ns/1ps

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

    // Wait for a clock edge
    @(posedge i_clk);

    // Scenario: Simultaneous push and pop
    // Push a write request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000001;

    // Wait for a clock edge
    @(posedge i_clk);

    // Simulate acceptance of the request
    i_accepted = 1;

    // Wait for a clock edge
    @(posedge i_clk);

    // Now pop the request (simulate that the request is being processed)
    i_req = 1; // Still requesting
    i_write = 0; // Now it's a read request
    i_rdata_valid = 1; // Simulate valid read data
    i_rdata = 128'hCAFEBABECAFEBABECAFEBABECAFEBABE; // Dummy read data

    // Wait for a clock edge
    @(posedge i_clk);

    // Check the buffer used count remains unchanged
    if (dut.wbuf_used_r !== 1) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Buffer used count should remain 1 after simultaneous push and pop."); end
    end

    // Acknowledge the read
    i_accepted = 0; // Reset accepted signal
    @(posedge i_clk);
    i_rdata_valid = 0; // Reset read data valid

    // Final check for acknowledgment
    if (!o_ack) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIMULTANEOUS_PUSH_POP] Acknowledgment should be high after processing the read request."); end
    end

    // End of test
    $display("PASS: [REQ_SIMULTANEOUS_PUSH_POP]");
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

    // Wait for reset
    @(posedge i_clk);
    
    // Test valid_with_buffered
    i_req = 1; i_write = 1; i_wdata = 128'hDEADBEEF; i_be = 16'hFFFF; i_addr = 32'h00000001;
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Reset acceptance
    @(posedge i_clk);
    
    // Check o_valid is asserted
    if (!o_valid) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_buffered: o_valid should be asserted."); end

    // Test valid_with_new_request
    i_req = 1; i_write = 0; i_addr = 32'h00000002; // New read request
    @(posedge i_clk);
    i_rdata = 128'hCAFEBABE; i_rdata_valid = 1; // Simulate read data valid
    @(posedge i_clk);
    
    // Check o_valid is asserted
    if (!o_valid) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_with_new_request: o_valid should be asserted."); end

    // Test valid_suppressed_waiting_rdata
    i_req = 1; i_write = 1; i_wdata = 128'hBEEFCAFE; i_be = 16'hFFFF; i_addr = 32'h00000003;
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance
    @(posedge i_clk);
    i_accepted = 0; // Reset acceptance
    @(posedge i_clk);
    
    // Check o_valid is asserted
    if (!o_valid) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid should be asserted."); end

    // Wait for read data to be valid
    i_rdata_valid = 1; // Simulate read data valid
    @(posedge i_clk);
    
    // Check o_valid is still asserted
    if (!o_valid) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_VALID_OUTPUT_CONTROL] valid_suppressed_waiting_rdata: o_valid should be asserted after read data valid."); end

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
    i_req = 1;
    i_write = 0; // Read request
    i_addr = 32'h0000_0000; // Example address
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance of the request
    @(posedge i_clk);
    i_rdata_valid = 1; // Simulate valid read data
    i_rdata = 128'h0000_0000_0000_0000_0000_0000_0000_0000; // Zero data
    @(posedge i_clk);
    
    // Check output for zero read data
    if (o_rdata !== 128'h0000_0000_0000_0000_0000_0000_0000_0000) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] Expected zero read data, got %h", o_rdata); end
    end

    // Reset signals
    i_req = 0;
    i_rdata_valid = 0;
    i_accepted = 0;

    // Test valid non-zero read data
    i_req = 1;
    i_write = 0; // Read request
    i_addr = 32'h0000_0001; // Example address
    @(posedge i_clk);
    i_accepted = 1; // Simulate acceptance of the request
    @(posedge i_clk);
    i_rdata_valid = 1; // Simulate valid read data
    i_rdata = 128'hDEAD_BEEF_DEAD_BEEF_DEAD_BEEF_DEAD_BEEF; // Non-zero data
    @(posedge i_clk);
    
    // Check output for non-zero read data
    if (o_rdata !== 128'hDEAD_BEEF_DEAD_BEEF_DEAD_BEEF_DEAD_BEEF) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] Expected non-zero read data, got %h", o_rdata); end
    end

    // Final checks
    $display("PASS: [REQ_READ_DATA_FORWARDING]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module a25_wishbone_buf_combined_tb;
    tb_REQ_SIMULTANEOUS_PUSH_POP u_REQ_SIMULTANEOUS_PUSH_POP();
    tb_REQ_VALID_OUTPUT_CONTROL u_REQ_VALID_OUTPUT_CONTROL();
    tb_REQ_READ_DATA_FORWARDING u_REQ_READ_DATA_FORWARDING();

    initial begin
        wait (u_REQ_SIMULTANEOUS_PUSH_POP.__req_done && u_REQ_VALID_OUTPUT_CONTROL.__req_done && u_REQ_READ_DATA_FORWARDING.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
