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
    test_read_data(128'h0, 1);

    // Test valid non-zero read data
    test_read_data(128'hDEADBEEFCAFEBABE, 1);

    // If all tests pass
    $display("PASS: [REQ_READ_DATA_FORWARDING]");
    $finish;
  end

  // Task to perform read data test
  task test_read_data(input [DATA_WIDTH-1:0] read_data, input bit req);
    begin
      // Prepare read request
      i_req = req;
      i_write = 0; // Read operation
      i_addr = 32'h00000001; // Example address
      i_rdata = read_data; // Set expected read data
      i_rdata_valid = 0; // Initially not valid

      // Wait for a clock cycle
      @(posedge i_clk);
      i_req = 1; // Assert request
      @(posedge i_clk);
      i_req = 0; // Deassert request

      // Wait for acknowledgment
      wait(o_ack);
      // Now set read data valid
      i_rdata_valid = 1;

      // Wait for another clock cycle to allow DUT to process
      @(posedge i_clk);
      // Check if output read data matches expected read data
      if (o_rdata !== read_data) begin
        $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] Expected o_rdata = %h, got %h", read_data, o_rdata);
      end

      // Clear read data valid
      i_rdata_valid = 0;
      // Wait for acknowledgment to settle
      @(posedge i_clk);
      if (!o_ack) begin
        $fatal(1, "FAIL: [REQ_READ_DATA_FORWARDING] Acknowledgment not received after read operation");
      end
    end
  endtask

endmodule
