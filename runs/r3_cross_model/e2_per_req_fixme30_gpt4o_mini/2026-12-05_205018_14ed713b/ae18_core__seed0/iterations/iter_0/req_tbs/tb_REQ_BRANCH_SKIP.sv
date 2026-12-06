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
    // Setup for skip_if_zero
    // Example: Set status flags to zero and check if skip occurs
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_zero failed");
    end
  endtask

  task test_skip_if_not_zero();
    // Setup for skip_if_not_zero
    // Example: Set status flags to non-zero and check if skip occurs
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_not_zero failed");
    end
  endtask

  task test_skip_if_not_carry();
    // Setup for skip_if_not_carry
    // Example: Set carry flag to 0 and check if skip occurs
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_not_carry failed");
    end
  endtask

  task test_skip_unconditional();
    // Setup for unconditional skip
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_unconditional failed");
    end
  endtask

  task test_skip_if_bcc();
    // Setup for skip_if_bcc
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_bcc failed");
    end
  endtask

  task test_bz_condition_true();
    // Setup for bz_condition_true
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bz_condition_true failed");
    end
  endtask

  task test_bz_condition_false();
    // Setup for bz_condition_false
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bz_condition_false failed");
    end
  endtask

  task test_bnz_condition_true();
    // Setup for bnz_condition_true
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnz_condition_true failed");
    end
  endtask

  task test_bnz_condition_false();
    // Setup for bnz_condition_false
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnz_condition_false failed");
    end
  endtask

  task test_bc_condition_true();
    // Setup for bc_condition_true
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bc_condition_true failed");
    end
  endtask

  task test_bc_condition_false();
    // Setup for bc_condition_false
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bc_condition_false failed");
    end
  endtask

  task test_bnc_condition_true();
    // Setup for bnc_condition_true
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnc_condition_true failed");
    end
  endtask

  task test_bnc_condition_false();
    // Setup for bnc_condition_false
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnc_condition_false failed");
    end
  endtask

  task test_bov_condition_true();
    // Setup for bov_condition_true
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bov_condition_true failed");
    end
  endtask

  task test_bov_condition_false();
    // Setup for bov_condition_false
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bov_condition_false failed");
    end
  endtask

  task test_bnov_condition_true();
    // Setup for bnov_condition_true
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnov_condition_true failed");
    end
  endtask

  task test_bnov_condition_false();
    // Setup for bnov_condition_false
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnov_condition_false failed");
    end
  endtask

  task test_bn_condition_true();
    // Setup for bn_condition_true
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bn_condition_true failed");
    end
  endtask

  task test_bn_condition_false();
    // Setup for bn_condition_false
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bn_condition_false failed");
    end
  endtask

  task test_bnn_condition_true();
    // Setup for bnn_condition_true
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnn_condition_true failed");
    end
  endtask

  task test_bnn_condition_false();
    // Setup for bnn_condition_false
    // Implement the logic to write to the DUT and check the output
    // ...
    // Check condition
    if (/* condition fails */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnn_condition_false failed");
    end
  endtask

endmodule
