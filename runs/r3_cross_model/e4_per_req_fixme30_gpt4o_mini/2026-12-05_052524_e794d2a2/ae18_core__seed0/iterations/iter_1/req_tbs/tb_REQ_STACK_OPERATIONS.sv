module tb_REQ_STACK_OPERATIONS;

  // Parameters
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam STACK_INIT = 16'hFFFC; // Initial stack pointer value
  localparam TOS_INIT = 16'hFFFF;    // Initial TOS value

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

  // Reset and stimulus generation
  initial begin
    rst_i = 1;
    #10 rst_i = 0; // Release reset after 10 time units
    #10; // Wait for DUT to stabilize
    run_tests();
  end

  // Task to run all tests
  task run_tests();
    test_stack_push();
    test_stack_pop();
    test_stack_write_stkptr();
    test_stack_write_tos();
    test_stack_overflow();
    test_stack_underflow();
    $display("PASS: [REQ_STACK_OPERATIONS]");
    $finish;
  endtask

  // Test stack push operation
  task test_stack_push();
    // Initialize stack pointer and TOS
    // Assuming stack pointer starts at 0xFFFC and TOS at 0xFFFF
    // Push operation should increment stack pointer and update TOS
    // Write to STKPTR and TOS registers
    // Example push instruction (pseudo)
    iwb_dat_i = 16'hXXXX; // Replace with actual push instruction
    iwb_ack_i = 1; // Simulate acknowledgment
    #10; // Wait for operation to settle

    // Check expected behavior
    if (/* condition to check stack pointer increment */) begin
      $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Stack push operation failed");
    end
  endtask

  // Test stack pop operation
  task test_stack_pop();
    // Initialize stack pointer and TOS
    // Assuming stack pointer starts at 0xFFFC and TOS at 0xFFFF
    // Pop operation should decrement stack pointer and update TOS
    // Write to STKPTR and TOS registers
    iwb_dat_i = 16'hYYYY; // Replace with actual pop instruction
    iwb_ack_i = 1; // Simulate acknowledgment
    #10; // Wait for operation to settle

    // Check expected behavior
    if (/* condition to check stack pointer decrement */) begin
      $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Stack pop operation failed");
    end
  endtask

  // Test stack write to STKPTR
  task test_stack_write_stkptr();
    // Write directly to STKPTR register
    dwb_dat_o = 8'hXX; // Example data to write
    dwb_ack_i = 1; // Simulate acknowledgment
    #10; // Wait for operation to settle

    // Check expected behavior
    if (/* condition to check STKPTR value */) begin
      $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Stack write to STKPTR failed");
    end
  endtask

  // Test stack write to TOS
  task test_stack_write_tos();
    // Write directly to TOS register
    dwb_dat_o = 8'hYY; // Example data to write
    dwb_ack_i = 1; // Simulate acknowledgment
    #10; // Wait for operation to settle

    // Check expected behavior
    if (/* condition to check TOS value */) begin
      $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Stack write to TOS failed");
    end
  endtask

  // Test stack overflow condition
  task test_stack_overflow();
    // Fill stack to overflow
    // Simulate multiple push operations
    for (int i = 0; i < /* max stack size */; i++) begin
      iwb_dat_i = 16'hXXXX; // Replace with actual push instruction
      iwb_ack_i = 1; // Simulate acknowledgment
      #10; // Wait for operation to settle
    end

    // Check overflow flag
    if (/* condition to check overflow flag */) begin
      $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Stack overflow condition failed");
    end
  endtask

  // Test stack underflow condition
  task test_stack_underflow();
    // Empty stack to underflow
    // Simulate multiple pop operations
    for (int i = 0; i < /* max stack size */; i++) begin
      iwb_dat_i = 16'hYYYY; // Replace with actual pop instruction
      iwb_ack_i = 1; // Simulate acknowledgment
      #10; // Wait for operation to settle
    end

    // Check underflow flag
    if (/* condition to check underflow flag */) begin
      $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Stack underflow condition failed");
    end
  endtask

endmodule
