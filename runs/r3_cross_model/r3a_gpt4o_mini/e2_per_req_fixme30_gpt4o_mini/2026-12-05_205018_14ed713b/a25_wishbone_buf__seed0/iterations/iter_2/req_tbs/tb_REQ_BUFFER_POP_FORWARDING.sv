module tb_REQ_BUFFER_POP_FORWARDING;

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

  // Task to check outputs
  task check_outputs(
    input logic expected_valid,
    input logic expected_write,
    input [DATA_WIDTH-1:0] expected_wdata,
    input [BE_WIDTH-1:0] expected_be,
    input [ADDR_WIDTH-1:0] expected_addr
  );
    @(posedge i_clk); // Wait for the next clock cycle
    if (o_valid !== expected_valid || o_write !== expected_write || 
        o_wdata !== expected_wdata || o_be !== expected_be || 
        o_addr !== expected_addr) begin
      $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] Output mismatch after buffering.");
    end
  endtask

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

    // Test case 1: pop_buffered_request
    // Step 1: Write a request to the buffer
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
    i_be = 16'hFFFF;
    i_addr = 32'h00000001;
    @(posedge i_clk);
    i_req = 0; // Release request

    // Step 2: Simulate acceptance of the request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 3: Check if the request is buffered
    check_outputs(1, 1, i_wdata, i_be, i_addr);

    // Step 4: Simulate acknowledgment of the buffered request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 5: Check if the request is popped
    @(posedge i_clk); // Wait for the next clock cycle
    if (o_ack !== 1) begin
      $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_buffered_request: Acknowledgment not received.");
    end

    // Test case 2: pop_with_multiple_buffered
    // Step 1: Write two requests to the buffer
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hCAFEBABECAFEBABECAFEBABECAFEBABE;
    i_be = 16'hFFFF;
    i_addr = 32'h00000002;
    @(posedge i_clk);
    i_req = 0; // Release request

    // Step 2: Simulate acceptance of the first request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 3: Write second request
    i_req = 1;
    i_write = 1;
    i_wdata = 128'hBEEFC0DEBEEFC0DEBEEFC0DEBEEFC0DE;
    i_be = 16'hFFFF;
    i_addr = 32'h00000003;
    @(posedge i_clk);
    i_req = 0; // Release request

    // Step 4: Simulate acceptance of the second request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 5: Check if both requests are buffered
    check_outputs(1, 1, 128'hBEEFC0DEBEEFC0DEBEEFC0DEBEEFC0DE, 16'hFFFF, 32'h00000003);

    // Step 6: Acknowledge the first request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 7: Check if the first request is popped
    @(posedge i_clk); // Wait for the next clock cycle
    if (o_ack !== 1) begin
      $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered: Acknowledgment for first request not received.");
    end

    // Step 8: Acknowledge the second request
    i_accepted = 1;
    @(posedge i_clk);
    i_accepted = 0;

    // Step 9: Check if the second request is popped
    @(posedge i_clk); // Wait for the next clock cycle
    if (o_ack !== 1) begin
      $fatal(1, "FAIL: [REQ_BUFFER_POP_FORWARDING] pop_with_multiple_buffered: Acknowledgment for second request not received.");
    end

    // All tests passed
    $display("PASS: [REQ_BUFFER_POP_FORWARDING]");
    $finish;
  end

endmodule
