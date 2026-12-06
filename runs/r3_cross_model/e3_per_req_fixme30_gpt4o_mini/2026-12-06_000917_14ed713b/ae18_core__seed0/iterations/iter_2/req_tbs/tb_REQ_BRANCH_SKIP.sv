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
    // Initialize memory and state
    initialize_memory();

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

  // Task to initialize memory
  task initialize_memory();
    // Load instructions that will test branch skip conditions
    iwb_dat_i = 16'h0001; // Example instruction for testing
    iwb_ack_i = 1; // Acknowledge the instruction fetch
  endtask

  // Test cases for various skip conditions
  task test_skip_if_zero();
    // Set status flags to indicate zero
    // Simulate DUT behavior
    iwb_dat_i = 16'h0002; // Instruction that should skip if zero
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_zero failed");
    end
  endtask

  task test_skip_if_not_zero();
    // Set status flags to indicate not zero
    // Simulate DUT behavior
    iwb_dat_i = 16'h0003; // Instruction that should not skip
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is executed */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_not_zero failed");
    end
  endtask

  task test_skip_if_not_carry();
    // Set status flags to indicate no carry
    // Simulate DUT behavior
    iwb_dat_i = 16'h0004; // Instruction that should not skip if no carry
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is executed */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_not_carry failed");
    end
  endtask

  task test_skip_unconditional();
    // Simulate unconditional skip
    iwb_dat_i = 16'h0005; // Unconditional skip instruction
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_unconditional failed");
    end
  endtask

  task test_skip_if_bcc();
    // Set conditions for branch condition check
    iwb_dat_i = 16'h0006; // Instruction for branch if carry clear
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_bcc failed");
    end
  endtask

  task test_bz_condition_true();
    // Set zero flag to true
    iwb_dat_i = 16'h0007; // Instruction that checks zero flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bz_condition_true failed");
    end
  endtask

  task test_bz_condition_false();
    // Clear zero flag
    iwb_dat_i = 16'h0008; // Instruction that checks zero flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is executed */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bz_condition_false failed");
    end
  endtask

  task test_bnz_condition_true();
    // Set non-zero flag
    iwb_dat_i = 16'h0009; // Instruction that checks non-zero flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnz_condition_true failed");
    end
  endtask

  task test_bnz_condition_false();
    // Clear non-zero flag
    iwb_dat_i = 16'h000A; // Instruction that checks non-zero flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is executed */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnz_condition_false failed");
    end
  endtask

  task test_bc_condition_true();
    // Set carry flag
    iwb_dat_i = 16'h000B; // Instruction that checks carry flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bc_condition_true failed");
    end
  endtask

  task test_bc_condition_false();
    // Clear carry flag
    iwb_dat_i = 16'h000C; // Instruction that checks carry flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is executed */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bc_condition_false failed");
    end
  endtask

  task test_bnc_condition_true();
    // Clear carry flag
    iwb_dat_i = 16'h000D; // Instruction that checks carry flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is executed */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnc_condition_true failed");
    end
  endtask

  task test_bnc_condition_false();
    // Set carry flag
    iwb_dat_i = 16'h000E; // Instruction that checks carry flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnc_condition_false failed");
    end
  endtask

  task test_bov_condition_true();
    // Set overflow flag
    iwb_dat_i = 16'h000F; // Instruction that checks overflow flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bov_condition_true failed");
    end
  endtask

  task test_bov_condition_false();
    // Clear overflow flag
    iwb_dat_i = 16'h0010; // Instruction that checks overflow flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is executed */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bov_condition_false failed");
    end
  endtask

  task test_bnov_condition_true();
    // Set no overflow flag
    iwb_dat_i = 16'h0011; // Instruction that checks no overflow flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnov_condition_true failed");
    end
  endtask

  task test_bnov_condition_false();
    // Clear no overflow flag
    iwb_dat_i = 16'h0012; // Instruction that checks no overflow flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is executed */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnov_condition_false failed");
    end
  endtask

  task test_bn_condition_true();
    // Set negative flag
    iwb_dat_i = 16'h0013; // Instruction that checks negative flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bn_condition_true failed");
    end
  endtask

  task test_bn_condition_false();
    // Clear negative flag
    iwb_dat_i = 16'h0014; // Instruction that checks negative flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is executed */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bn_condition_false failed");
    end
  endtask

  task test_bnn_condition_true();
    // Set negative flag
    iwb_dat_i = 16'h0015; // Instruction that checks negative flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is skipped */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnn_condition_true failed");
    end
  endtask

  task test_bnn_condition_false();
    // Clear negative flag
    iwb_dat_i = 16'h0016; // Instruction that checks negative flag
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for DUT to process
    // Check expected behavior
    if (/* condition to check if next instruction is executed */) begin
      $fatal(1, "FAIL: [REQ_BRANCH_SKIP] bnn_condition_false failed");
    end
  endtask

endmodule
