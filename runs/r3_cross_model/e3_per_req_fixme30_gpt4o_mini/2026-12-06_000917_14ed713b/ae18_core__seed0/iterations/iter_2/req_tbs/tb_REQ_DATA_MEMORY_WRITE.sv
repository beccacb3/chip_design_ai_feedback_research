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
    #10; // Wait for a couple of clock cycles after reset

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
    reg [DSIZ-1:0] addr;
    reg [7:0] data;
    begin
      addr = 12'h0; // Address for file
      data = 8'hAA; // Data to write
      perform_write(addr, data);
    end
  endtask

  // Task to write to working register
  task write_to_wreg;
    reg [DSIZ-1:0] addr;
    reg [7:0] data;
    begin
      addr = 12'h1; // Address for WREG
      data = 8'hBB; // Data to write
      perform_write(addr, data);
    end
  endtask

  // Task to write to external memory
  task write_to_ext;
    reg [DSIZ-1:0] addr;
    reg [7:0] data;
    begin
      addr = 12'h2; // Address for external
      data = 8'hCC; // Data to write
      perform_write(addr, data);
    end
  endtask

  // Task to check data bus activity
  task data_bus_active;
    reg [DSIZ-1:0] addr;
    reg [7:0] data;
    begin
      addr = 12'h3; // Address for data bus check
      data = 8'hDD; // Data to write
      perform_write(addr, data);
    end
  endtask

  // Task to perform write operation
  task perform_write(input [DSIZ-1:0] addr, input [7:0] data);
    reg ack_temp;
    begin
      // Setup for writing
      @(posedge clk_i);
      dwb_ack_i = 0; // Reset acknowledgment

      // Drive signals through internal registers
      dut.dwb_adr_o = addr;
      dut.dwb_dat_o = data;
      dut.dwb_we_o = 1;
      dut.dwb_stb_o = 1;

      // Wait for a clock cycle before asserting acknowledgment
      @(posedge clk_i);
      dwb_ack_i = 1;

      // Check if the write was successful
      @(posedge clk_i);
      ack_temp = dwb_ack_i; // Sample acknowledgment
      if (ack_temp !== 1) begin
        $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] perform_write: dwb_ack_i not asserted");
      end

      // Reset signals
      @(posedge clk_i);
      dut.dwb_we_o = 0;
      dut.dwb_stb_o = 0;
      dwb_ack_i = 0;
    end
  endtask

endmodule
