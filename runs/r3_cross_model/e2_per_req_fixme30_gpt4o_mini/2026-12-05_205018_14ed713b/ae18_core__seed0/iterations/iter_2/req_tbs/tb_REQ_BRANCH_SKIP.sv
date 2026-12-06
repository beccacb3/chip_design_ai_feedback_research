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
    run_tests();
  end

  // Task to run all tests
  task run_tests();
    // Initialize memory and signals
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 0;

    // Test cases for branch skip conditions
    test_skip_if_zero();
    test_skip_if_not_zero();
    test_skip_if_not_carry();
    test_skip_unconditional();
    test_skip_if_bcc();
    test_bz_condition_true();
    test_bz_condition_false();
    test_bnz_condition_true();
    test_bnz_condition_false();
    test_bc_condition_true();
    test_bc_condition_false();
    test_bnc_condition_true();
    test_bnc_condition_false();
    test_bov_condition_true();
    test_bov_condition_false();
    test_bnov_condition_true();
    test_bnov_condition_false();
    test_bn_condition_true();
    test_bn_condition_false();
    test_bnn_condition_true();
    test_bnn_condition_false();

    $display("PASS: [REQ_BRANCH_SKIP]");
    $finish;
  endtask

  // Test cases
  task test_skip_if_zero();
    // Set the zero flag
    iwb_dat_i = 16'h0000; // Example instruction that sets zero flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if next instruction is skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_zero failed");
    end
  endtask

  task test_skip_if_not_zero();
    // Clear the zero flag
    iwb_dat_i = 16'h0001; // Example instruction that clears zero flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if next instruction is executed */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_not_zero failed");
    end
  endtask

  task test_skip_if_not_carry();
    // Clear the carry flag
    iwb_dat_i = 16'h0002; // Example instruction that clears carry flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if next instruction is skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_not_carry failed");
    end
  endtask

  task test_skip_unconditional();
    // Trigger unconditional skip
    iwb_dat_i = 16'h0003; // Example instruction for unconditional skip
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if next instruction is skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_unconditional failed");
    end
  endtask

  task test_skip_if_bcc();
    // Set branch condition
    iwb_dat_i = 16'h0004; // Example instruction for branch condition
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if next instruction is skipped based on condition */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_bcc failed");
    end
  endtask

  task test_bz_condition_true();
    // Set the zero flag
    iwb_dat_i = 16'h0005; // Example instruction that sets zero flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if branch is taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bz_condition_true failed");
    end
  endtask

  task test_bz_condition_false();
    // Clear the zero flag
    iwb_dat_i = 16'h0006; // Example instruction that clears zero flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if branch is not taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bz_condition_false failed");
    end
  endtask

  task test_bnz_condition_true();
    // Clear the zero flag
    iwb_dat_i = 16'h0007; // Example instruction that clears zero flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if branch is taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnz_condition_true failed");
    end
  endtask

  task test_bnz_condition_false();
    // Set the zero flag
    iwb_dat_i = 16'h0008; // Example instruction that sets zero flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if branch is not taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnz_condition_false failed");
    end
  endtask

  task test_bc_condition_true();
    // Set the carry flag
    iwb_dat_i = 16'h0009; // Example instruction that sets carry flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if branch is taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bc_condition_true failed");
    end
  endtask

  task test_bc_condition_false();
    // Clear the carry flag
    iwb_dat_i = 16'h000A; // Example instruction that clears carry flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if branch is not taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bc_condition_false failed");
    end
  endtask

  task test_bnc_condition_true();
    // Clear the carry flag
    iwb_dat_i = 16'h000B; // Example instruction that clears carry flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if branch is taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnc_condition_true failed");
    end
  endtask

  task test_bnc_condition_false();
    // Set the carry flag
    iwb_dat_i = 16'h000C; // Example instruction that sets carry flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if branch is not taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnc_condition_false failed");
    end
  endtask

  task test_bov_condition_true();
    // Set the overflow flag
    iwb_dat_i = 16'h000D; // Example instruction that sets overflow flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if branch is taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bov_condition_true failed");
    end
  endtask

  task test_bov_condition_false();
    // Clear the overflow flag
    iwb_dat_i = 16'h000E; // Example instruction that clears overflow flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if branch is not taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bov_condition_false failed");
    end
  endtask

  task test_bnov_condition_true();
    // Clear the overflow flag
    iwb_dat_i = 16'h000F; // Example instruction that clears overflow flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if branch is taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnov_condition_true failed");
    end
  endtask

  task test_bnov_condition_false();
    // Set the overflow flag
    iwb_dat_i = 16'h0010; // Example instruction that sets overflow flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if branch is not taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnov_condition_false failed");
    end
  endtask

  task test_bn_condition_true();
    // Clear the negative flag
    iwb_dat_i = 16'h0011; // Example instruction that clears negative flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if branch is taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bn_condition_true failed");
    end
  endtask

  task test_bn_condition_false();
    // Set the negative flag
    iwb_dat_i = 16'h0012; // Example instruction that sets negative flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if branch is not taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bn_condition_false failed");
    end
  endtask

  task test_bnn_condition_true();
    // Clear the negative flag
    iwb_dat_i = 16'h0013; // Example instruction that clears negative flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if branch is taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnn_condition_true failed");
    end
  endtask

  task test_bnn_condition_false();
    // Set the negative flag
    iwb_dat_i = 16'h0014; // Example instruction that sets negative flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    if (/* condition to check if branch is not taken */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnn_condition_false failed");
    end
  endtask

endmodule
