module tb_REQ_CLOCK_QUARTERS;

  // Parameters for the DUT
  localparam ISIZ = 20;
  localparam DSIZ = 12;

  // DUT signals
  logic clk_i;
  logic rst_i;
  logic [ISIZ-1:0] iwb_adr_o;
  logic [15:0] iwb_dat_o;
  logic iwb_stb_o, iwb_we_o;
  logic [1:0] iwb_sel_o;
  logic [15:0] iwb_dat_i;
  logic iwb_ack_i;
  logic [DSIZ-1:0] dwb_adr_o;
  logic [7:0] dwb_dat_o;
  logic dwb_stb_o, dwb_we_o;
  logic [7:0] dwb_dat_i;
  logic dwb_ack_i;
  logic [1:0] int_i;
  logic [7:6] inte_i;
  logic wb_clk_o;
  logic wb_rst_o;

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
    forever #5 clk_i = ~clk_i; // 10 time units period
  end

  // Test procedure
  initial begin
    // Initialize signals
    rst_i = 1;
    iwb_dat_i = 0;
    dwb_dat_i = 0;
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 0;

    // Reset the DUT
    #10 rst_i = 0;
    #10 rst_i = 1;

    // Test scenarios
    test_quarter_advance_enabled();
    test_quarter_bus_stall();
    test_quarter_sleep_stall();
    test_quarter_q0();
    test_quarter_q1();
    test_quarter_q2();
    test_quarter_q3();

    // End of tests
    $display("PASS: [REQ_CLOCK_QUARTERS]");
    $finish;
  end

  // Task to test quarter advance enabled
  task test_quarter_advance_enabled();
    // Simulate conditions for quarter advance
    iwb_ack_i = 1;
    dwb_ack_i = 1;
    #10; // Wait for a clock cycle

    // Check if quarter advances
    if (dut.wb_clk_o != 1) // Check if quarter clock is active
      $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter advance not enabled");
  endtask

  // Task to test quarter bus stall
  task test_quarter_bus_stall();
    // Simulate bus stall
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    #10; // Wait for a clock cycle

    // Check if quarter does not advance
    if (dut.wb_clk_o == 1) // Check if quarter clock is active
      $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter advanced during bus stall");
  endtask

  // Task to test quarter sleep stall
  task test_quarter_sleep_stall();
    // Simulate conditions for sleep mode
    iwb_ack_i = 1;
    dwb_ack_i = 1;
    #10; // Allow time for the DUT to process

    // Set DUT to sleep mode
    dut.rFSM = 4'h3; // Assuming FSM_SLEEP is 4'h3
    #10; // Wait for a clock cycle

    // Check if quarter does not advance
    if (dut.wb_clk_o == 1) // Check if quarter clock is active
      $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter advanced during sleep mode");
  endtask

  // Task to test quarter Q0
  task test_quarter_q0();
    // Simulate conditions for Q0
    iwb_ack_i = 1;
    dwb_ack_i = 1;
    #10; // Wait for a clock cycle

    // Check if in quarter Q0
    if (dut.wb_clk_o != 0) // Check if quarter clock is in Q0
      $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] not in quarter Q0");
  endtask

  // Task to test quarter Q1
  task test_quarter_q1();
    // Simulate conditions for Q1
    iwb_ack_i = 1;
    dwb_ack_i = 1;
    #10; // Wait for a clock cycle

    // Check if in quarter Q1
    if (dut.wb_clk_o != 1) // Check if quarter clock is in Q1
      $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] not in quarter Q1");
  endtask

  // Task to test quarter Q2
  task test_quarter_q2();
    // Simulate conditions for Q2
    iwb_ack_i = 1;
    dwb_ack_i = 1;
    #10; // Wait for a clock cycle

    // Check if in quarter Q2
    if (dut.wb_clk_o != 2) // Check if quarter clock is in Q2
      $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] not in quarter Q2");
  endtask

  // Task to test quarter Q3
  task test_quarter_q3();
    // Simulate conditions for Q3
    iwb_ack_i = 1;
    dwb_ack_i = 1;
    #10; // Wait for a clock cycle

    // Check if in quarter Q3
    if (dut.wb_clk_o != 3) // Check if quarter clock is in Q3
      $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] not in quarter Q3");
  endtask

endmodule
