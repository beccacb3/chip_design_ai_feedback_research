module tb_REQ_BRANCH_SKIP;

  // Parameters
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam WSIZ = 16;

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
    forever #5 clk_i = ~clk_i; // 10 time units clock period
  end

  // Reset and stimulus generation
  initial begin
    rst_i = 1;
    #15 rst_i = 0; // Release reset after 15 time units
    #10; // Wait for DUT to stabilize
    run_tests();
  end

  // Task to run all tests
  task run_tests();
    // Initialize memory and state
    initialize_memory();

    // Test cases for branch skip conditions
    test_skip_if_zero();
    test_skip_if_not_zero();
    test_skip_if_not_carry();
    test_skip_unconditional();
    test_skip_if_bcc();
    test_bz_condition();
    test_bnz_condition();
    test_bc_condition();
    test_bnc_condition();
    test_bov_condition();
    test_bnov_condition();
    test_bn_condition();
    test_bnn_condition();

    // If all tests pass
    $display("PASS: [REQ_BRANCH_SKIP]");
    $finish;
  endtask

  // Initialize memory and state
  task initialize_memory();
    // Initialize instruction and data memory as needed
    iwb_dat_i = 16'h0000; // Example instruction
    iwb_ack_i = 1'b1; // Acknowledge instruction fetch
    dwb_ack_i = 1'b1; // Acknowledge data fetch
    // Initialize status flags (example values)
    // Assuming rSTATUS_ is a register in the DUT that holds status flags
    // Set flags as needed for testing
  endtask

  // Test cases for branch skip conditions
  task test_skip_if_zero();
    // Set up condition for skip if zero
    iwb_dat_i = 16'hXXXX; // Replace with actual instruction that sets zero flag
    iwb_ack_i = 1'b1;
    @(posedge clk_i);
    // Check if the next instruction was skipped
    if (/* condition to check if skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_zero failed");
    end
  endtask

  task test_skip_if_not_zero();
    // Set up condition for skip if not zero
    iwb_dat_i = 16'hXXXX; // Replace with actual instruction that sets non-zero flag
    iwb_ack_i = 1'b1;
    @(posedge clk_i);
    if (/* condition to check if skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_not_zero failed");
    end
  endtask

  task test_skip_if_not_carry();
    // Set up condition for skip if not carry
    iwb_dat_i = 16'hXXXX; // Replace with actual instruction that sets carry flag
    iwb_ack_i = 1'b1;
    @(posedge clk_i);
    if (/* condition to check if skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_not_carry failed");
    end
  endtask

  task test_skip_unconditional();
    // Set up unconditional skip
    iwb_dat_i = 16'hXXXX; // Replace with actual unconditional skip instruction
    iwb_ack_i = 1'b1;
    @(posedge clk_i);
    if (/* condition to check if skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_unconditional failed");
    end
  endtask

  task test_skip_if_bcc();
    // Set up condition for branch if carry clear
    iwb_dat_i = 16'hXXXX; // Replace with actual instruction for BCC
    iwb_ack_i = 1'b1;
    @(posedge clk_i);
    if (/* condition to check if skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_bcc failed");
    end
  endtask

  task test_bz_condition();
    // Test for branch if zero condition
    iwb_dat_i = 16'hXXXX; // Replace with actual instruction for BZ
    iwb_ack_i = 1'b1;
    @(posedge clk_i);
    if (/* condition to check if branch taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bz_condition failed");
    end
  endtask

  task test_bnz_condition();
    // Test for branch if not zero condition
    iwb_dat_i = 16'hXXXX; // Replace with actual instruction for BNZ
    iwb_ack_i = 1'b1;
    @(posedge clk_i);
    if (/* condition to check if branch taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnz_condition failed");
    end
  endtask

  task test_bc_condition();
    // Test for branch if carry condition
    iwb_dat_i = 16'hXXXX; // Replace with actual instruction for BC
    iwb_ack_i = 1'b1;
    @(posedge clk_i);
    if (/* condition to check if branch taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bc_condition failed");
    end
  endtask

  task test_bnc_condition();
    // Test for branch if not carry condition
    iwb_dat_i = 16'hXXXX; // Replace with actual instruction for BNC
    iwb_ack_i = 1'b1;
    @(posedge clk_i);
    if (/* condition to check if branch taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnc_condition failed");
    end
  endtask

  task test_bov_condition();
    // Test for branch if overflow condition
    iwb_dat_i = 16'hXXXX; // Replace with actual instruction for BOV
    iwb_ack_i = 1'b1;
    @(posedge clk_i);
    if (/* condition to check if branch taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bov_condition failed");
    end
  endtask

  task test_bnov_condition();
    // Test for branch if not overflow condition
    iwb_dat_i = 16'hXXXX; // Replace with actual instruction for BNOV
    iwb_ack_i = 1'b1;
    @(posedge clk_i);
    if (/* condition to check if branch taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnov_condition failed");
    end
  endtask

  task test_bn_condition();
    // Test for branch if negative condition
    iwb_dat_i = 16'hXXXX; // Replace with actual instruction for BN
    iwb_ack_i = 1'b1;
    @(posedge clk_i);
    if (/* condition to check if branch taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bn_condition failed");
    end
  endtask

  task test_bnn_condition();
    // Test for branch if not negative condition
    iwb_dat_i = 16'hXXXX; // Replace with actual instruction for BNN
    iwb_ack_i = 1'b1;
    @(posedge clk_i);
    if (/* condition to check if branch taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnn_condition failed");
    end
  endtask

endmodule
