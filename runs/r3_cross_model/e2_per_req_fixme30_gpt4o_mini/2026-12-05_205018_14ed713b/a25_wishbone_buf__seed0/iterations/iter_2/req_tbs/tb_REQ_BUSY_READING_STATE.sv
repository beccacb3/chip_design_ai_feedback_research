module tb_REQ_BUSY_READING_STATE;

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
  wire         o_ack;
  wire         o_valid;
  wire         o_write;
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
    i_addr = 32'hA5A5A5A5; // Example address
    @(posedge i_clk);
    
    // Check for valid output and acknowledgment
    @(posedge i_clk); // Wait for another clock cycle
    if (!o_valid || !o_ack) begin
      $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Read request not acknowledged properly.");
    end

    // Check busy_reading is set
    if (!o_write) begin
      $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_write should be low for read request.");
    end

    // Simulate read data valid
    @(posedge i_clk);
    i_rdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF; // Example read data
    i_rdata_valid = 1; // Indicate read data is valid
    @(posedge i_clk);
    i_rdata_valid = 0; // Clear valid signal

    // Allow time for DUT to process the valid read data
    @(posedge i_clk);
    @(posedge i_clk); // Additional clock cycle to ensure DUT processes the data

    // Check busy_reading is cleared
    if (o_valid) begin
      $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid should be low after read data is valid.");
    end

    // Final check for acknowledgment
    if (!o_ack) begin
      $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Read transaction not acknowledged after data valid.");
    end

    // All tests passed
    $display("PASS: [REQ_BUSY_READING_STATE]");
    $finish;
  end

endmodule
