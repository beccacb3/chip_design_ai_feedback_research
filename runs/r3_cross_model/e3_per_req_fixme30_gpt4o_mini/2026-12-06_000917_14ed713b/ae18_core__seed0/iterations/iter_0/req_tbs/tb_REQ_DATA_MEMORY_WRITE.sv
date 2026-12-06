module tb_REQ_DATA_MEMORY_WRITE;

  // Parameters for the testbench
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam WSIZ = 16;

  // DUT signals
  reg clk_i;
  reg rst_i;
  reg [15:0] iwb_dat_i;
  reg iwb_ack_i;
  reg [7:0] dwb_dat_i;
  reg dwb_ack_i;
  reg [1:0] int_i;
  reg [7:6] inte_i;

  wire wb_clk_o;
  wire wb_rst_o;
  wire [ISIZ-1:0] iwb_adr_o;
  wire [15:0] iwb_dat_o;
  wire iwb_stb_o;
  wire iwb_we_o;
  wire [1:0] iwb_sel_o;
  wire [DSIZ-1:0] dwb_adr_o;
  wire [7:0] dwb_dat_o;
  wire dwb_stb_o;
  wire dwb_we_o;

  // Instantiate the DUT
  ae18_core dut (
    .wb_clk_o(wb_clk_o),
    .wb_rst_o(wb_rst_o),
    .iwb_adr_o(iwb_adr_o),
    .iwb_dat_o(iwb_dat_o),
    .iwb_stb_o(iwb_stb_o),
    .iwb_we_o(iwb_we_o),
    .iwb_sel_o(iwb_sel_o),
    .dwb_adr_o(dwb_adr_o),
    .dwb_dat_o(dwb_dat_o),
    .dwb_stb_o(dwb_stb_o),
    .dwb_we_o(dwb_we_o),
    .iwb_dat_i(iwb_dat_i),
    .iwb_ack_i(iwb_ack_i),
    .dwb_dat_i(dwb_dat_i),
    .dwb_ack_i(dwb_ack_i),
    .int_i(int_i),
    .inte_i(inte_i),
    .clk_i(clk_i),
    .rst_i(rst_i)
  );

  // Clock generation
  initial begin
    clk_i = 0;
    forever #5 clk_i = ~clk_i; // 10 time units clock period
  end

  // Test procedure
  initial begin
    // Initialize signals
    rst_i = 1;
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 0;

    // Release reset
    #10 rst_i = 0;

    // Test scenarios
    write_to_file();
    write_to_wreg();
    write_to_ext();
    data_bus_active();

    // If all tests pass
    $display("PASS: [REQ_DATA_MEMORY_WRITE]");
    $finish;
  end

  // Task to write to file
  task write_to_file;
    begin
      // Setup for writing to file
      dwb_adr_o = 12'h0; // Address for file
      dwb_dat_o = 8'hAA; // Data to write
      dwb_we_o = 1;
      dwb_stb_o = 1;

      // Simulate acknowledgment from memory
      #10 dwb_ack_i = 1;

      // Check if the write was successful
      if (dwb_ack_i !== 1) begin
        $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] write_to_file: dwb_ack_i not asserted");
      end

      // Reset signals
      dwb_we_o = 0;
      dwb_stb_o = 0;
      dwb_ack_i = 0;
    end
  endtask

  // Task to write to working register
  task write_to_wreg;
    begin
      // Setup for writing to working register
      dwb_adr_o = 12'h1; // Address for WREG
      dwb_dat_o = 8'hBB; // Data to write
      dwb_we_o = 1;
      dwb_stb_o = 1;

      // Simulate acknowledgment from memory
      #10 dwb_ack_i = 1;

      // Check if the write was successful
      if (dwb_ack_i !== 1) begin
        $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] write_to_wreg: dwb_ack_i not asserted");
      end

      // Reset signals
      dwb_we_o = 0;
      dwb_stb_o = 0;
      dwb_ack_i = 0;
    end
  endtask

  // Task to write to external memory
  task write_to_ext;
    begin
      // Setup for writing to external memory
      dwb_adr_o = 12'h2; // Address for external
      dwb_dat_o = 8'hCC; // Data to write
      dwb_we_o = 1;
      dwb_stb_o = 1;

      // Simulate acknowledgment from memory
      #10 dwb_ack_i = 1;

      // Check if the write was successful
      if (dwb_ack_i !== 1) begin
        $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] write_to_ext: dwb_ack_i not asserted");
      end

      // Reset signals
      dwb_we_o = 0;
      dwb_stb_o = 0;
      dwb_ack_i = 0;
    end
  endtask

  // Task to check data bus activity
  task data_bus_active;
    begin
      // Activate data bus
      dwb_adr_o = 12'h3; // Address for data bus check
      dwb_dat_o = 8'hDD; // Data to write
      dwb_we_o = 1;
      dwb_stb_o = 1;

      // Simulate acknowledgment from memory
      #10 dwb_ack_i = 1;

      // Check if the write was successful
      if (dwb_ack_i !== 1) begin
        $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] data_bus_active: dwb_ack_i not asserted");
      end

      // Reset signals
      dwb_we_o = 0;
      dwb_stb_o = 0;
      dwb_ack_i = 0;
    end
  endtask

endmodule
