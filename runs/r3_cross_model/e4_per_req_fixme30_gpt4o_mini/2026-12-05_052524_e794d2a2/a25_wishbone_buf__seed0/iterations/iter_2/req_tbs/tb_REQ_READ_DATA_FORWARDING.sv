module tb_REQ_READ_DATA_FORWARDING;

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
    $finish;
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
        $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] Expected o_rdata = %h, got %h", expected_data, o_rdata);
      end

      // Check if acknowledgment is asserted
      if (!o_ack) begin
        $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] o_ack should be asserted after read operation");
      end

      // Check if valid signal is asserted
      if (!o_valid) begin
        $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] o_valid should be asserted after read operation");
      end
    end
  endtask

endmodule
