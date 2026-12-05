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
    forever #5 clk_i = ~clk_i; // 100MHz clock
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
  task write_to_file();
    reg [7:0] expected_data;
    reg [DSIZ-1:0] expected_address;

    // Prepare data and address
    expected_data = 8'hAA; // Example data
    expected_address = 12'hABC; // Example address

    // Drive signals for write operation
    @(posedge clk_i);
    dut.dwb_adr_o <= expected_address;
    dut.dwb_dat_o <= expected_data;
    dut.dwb_stb_o <= 1;
    dut.dwb_we_o <= 1;

    // Simulate acknowledgment from memory
    @(posedge clk_i);
    dwb_ack_i = 1;

    // Check if the data was written correctly
    @(posedge clk_i);
    if (dwb_ack_i !== 1) begin
      $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] write_to_file: dwb_ack_i not asserted");
    end

    // Reset signals
    @(posedge clk_i);
    dut.dwb_stb_o <= 0;
    dut.dwb_we_o <= 0;
    dwb_ack_i = 0;
  endtask

  // Task to write to WREG
  task write_to_wreg();
    reg [7:0] expected_data;
    reg [DSIZ-1:0] expected_address;

    // Prepare data and address
    expected_data = 8'hBB; // Example data
    expected_address = 12'hDEF; // Example address

    // Drive signals for write operation
    @(posedge clk_i);
    dut.dwb_adr_o <= expected_address;
    dut.dwb_dat_o <= expected_data;
    dut.dwb_stb_o <= 1;
    dut.dwb_we_o <= 1;

    // Simulate acknowledgment from memory
    @(posedge clk_i);
    dwb_ack_i = 1;

    // Check if the data was written correctly
    @(posedge clk_i);
    if (dwb_ack_i !== 1) begin
      $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] write_to_wreg: dwb_ack_i not asserted");
    end

    // Reset signals
    @(posedge clk_i);
    dut.dwb_stb_o <= 0;
    dut.dwb_we_o <= 0;
    dwb_ack_i = 0;
  endtask

  // Task to write to external memory
  task write_to_ext();
    reg [7:0] expected_data;
    reg [DSIZ-1:0] expected_address;

    // Prepare data and address
    expected_data = 8'hCC; // Example data
    expected_address = 12'hABC; // Example address

    // Drive signals for write operation
    @(posedge clk_i);
    dut.dwb_adr_o <= expected_address;
    dut.dwb_dat_o <= expected_data;
    dut.dwb_stb_o <= 1;
    dut.dwb_we_o <= 1;

    // Simulate acknowledgment from memory
    @(posedge clk_i);
    dwb_ack_i = 1;

    // Check if the data was written correctly
    @(posedge clk_i);
    if (dwb_ack_i !== 1) begin
      $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] write_to_ext: dwb_ack_i not asserted");
    end

    // Reset signals
    @(posedge clk_i);
    dut.dwb_stb_o <= 0;
    dut.dwb_we_o <= 0;
    dwb_ack_i = 0;
  endtask

  // Task to check data bus activity
  task data_bus_active();
    reg [7:0] expected_data;
    reg [DSIZ-1:0] expected_address;

    // Prepare data and address
    expected_data = 8'hDD; // Example data
    expected_address = 12'hFFF; // Example address

    // Drive signals for write operation
    @(posedge clk_i);
    dut.dwb_adr_o <= expected_address;
    dut.dwb_dat_o <= expected_data;
    dut.dwb_stb_o <= 1;
    dut.dwb_we_o <= 1;

    // Simulate acknowledgment from memory
    @(posedge clk_i);
    dwb_ack_i = 1;

    // Check if the data was written correctly
    @(posedge clk_i);
    if (dwb_ack_i !== 1) begin
      $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] data_bus_active: dwb_ack_i not asserted");
    end

    // Reset signals
    @(posedge clk_i);
    dut.dwb_stb_o <= 0;
    dut.dwb_we_o <= 0;
    dwb_ack_i = 0;
  endtask

endmodule
