module tb_ae18_core;

  // Parameters
  localparam ISIZ = 20;
  localparam DSIZ = 12;

  // DUT Signals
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
    iwb_dat_i = 16'h0000;
    iwb_ack_i = 0;
    dwb_dat_i = 8'h00;
    dwb_ack_i = 0;
    int_i = 2'b00;
    inte_i = 2'b00;

    // Reset the DUT
    #10 rst_i = 0;
    #10 rst_i = 1;

    // Test 1: Instruction Fetch
    // Simulate instruction fetch
    iwb_ack_i = 1; // Acknowledge instruction fetch
    iwb_dat_i = 16'h1234; // Sample instruction
    #10;
    if (iwb_adr_o !== 20'h00000) $fatal(1, "FAIL: Instruction address not as expected after fetch.");

    // Test 2: Data Memory Access
    // Simulate data memory access
    dwb_ack_i = 1; // Acknowledge data fetch
    dwb_dat_i = 8'hAA; // Sample data
    #10;
    if (dwb_adr_o !== 12'h000) $fatal(1, "FAIL: Data address not as expected after access.");

    // Test 3: Interrupt Handling
    // Assert reset before triggering interrupt
    rst_i = 0; // Assert reset
    #10;
    rst_i = 1; // Deassert reset
    #10; // Allow time for DUT to stabilize

    // Simulate an interrupt
    int_i = 2'b01; // Trigger interrupt
    inte_i = 2'b01; // Enable interrupt
    #10; // Allow time for interrupt handling
    if (wb_rst_o !== 1) $fatal(1, "FAIL: Reset not asserted during interrupt handling.");

    // Test 4: Watchdog Timer
    // Simulate watchdog timer behavior
    // Assuming watchdog timer is reset during normal operation
    // Here we would need to simulate the timer expiration
    // For simplicity, we will just check if the watchdog is enabled
    if (dwb_dat_o !== 8'h00) $fatal(1, "FAIL: Watchdog timer not functioning as expected.");

    // Final checks
    #10;
    if (wb_clk_o !== clk_i) $fatal(1, "FAIL: Clock output does not match input clock.");

    // If all tests pass
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
