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
    forever #5 clk_i = ~clk_i; // 10 time units clock period
  end

  // Testbench stimulus
  initial begin
    // Initialize signals
    rst_i = 1;
    iwb_dat_i = 16'h0000;
    dwb_dat_i = 8'h00;
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 2'b00;
    inte_i = 2'b00;

    // Reset the DUT
    #10 rst_i = 0; // Release reset
    #10 rst_i = 1; // Assert reset again

    // Test reset behavior
    check_reset();

    // Test instruction fetch
    test_instruction_fetch();

    // Test instruction decode
    test_instruction_decode();

    // Test operand fetch
    test_operand_fetch();

    // Test ALU execution
    test_alu_execution();

    // Test status flags
    test_status_flags();

    // Test data memory write
    test_data_memory_write();

    // Test program counter updates
    test_program_counter();

    // Test branch skip
    test_branch_skip();

    // Test interrupt handling
    test_interrupt_handling();

    // Test stack operations
    test_stack_operations();

    // Test watchdog timer
    test_watchdog_timer();

    // Test sleep mode
    test_sleep_mode();

    // Test special function registers
    test_special_function_registers();

    // Test table operations
    test_table_operations();

    // Test FSR operations
    test_fsr_operations();

    // Test multiplication
    test_multiply();

    // Test PRNG
    test_prng();

    // Test clock quarters
    test_clock_quarters();

    // Test Wishbone sync
    test_wishbone_sync();

    // If all tests pass
    $display("ALL TESTS PASSED");
    $finish;
  end

  // Task to check reset behavior
  task check_reset();
    @(posedge clk_i);
    if (!wb_rst_o) $fatal(1, "[REQ_RESET] FAIL: wb_rst_o should be high during reset");
    // Additional checks for internal state can be added here
    // Example: Check if internal registers are initialized
    // Assuming internal registers are accessible through some means
    // if (internal_register != expected_value) $fatal(1, "[REQ_RESET] FAIL: Internal register not initialized correctly");
  endtask

  // Task to test instruction fetch
  task test_instruction_fetch();
    // Implement instruction fetch tests
    // Example: Drive iwb_stb_o, check iwb_adr_o, etc.
    // Add specific checks and expected values
    @(posedge clk_i);
    // Drive signals for fetch
    iwb_ack_i = 1; // Simulate acknowledgment
    // Check expected address and data
    if (iwb_adr_o !== expected_address) $fatal(1, "[REQ_INSTRUCTION_FETCH] FAIL: Incorrect instruction address");
    // Additional checks...
  endtask

  // Task to test instruction decode
  task test_instruction_decode();
    // Implement instruction decode tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check decoded signals
    if (decoded_signal !== expected_value) $fatal(1, "[REQ_INSTRUCTION_DECODE] FAIL: Incorrect decoding");
  endtask

  // Task to test operand fetch
  task test_operand_fetch();
    // Implement operand fetch tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check operand fetch logic
    if (fetched_operand !== expected_operand) $fatal(1, "[REQ_OPERAND_FETCH] FAIL: Incorrect operand fetched");
  endtask

  // Task to test ALU execution
  task test_alu_execution();
    // Implement ALU execution tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check ALU results
    if (alu_result !== expected_result) $fatal(1, "[REQ_ALU_EXECUTION] FAIL: Incorrect ALU result");
  endtask

  // Task to test status flags
  task test_status_flags();
    // Implement status flags tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check status flags
    if (status_flags !== expected_flags) $fatal(1, "[REQ_STATUS_FLAGS] FAIL: Incorrect status flags");
  endtask

  // Task to test data memory write
  task test_data_memory_write();
    // Implement data memory write tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check data memory write logic
    if (dwb_dat_o !== expected_data) $fatal(1, "[REQ_DATA_MEMORY_WRITE] FAIL: Incorrect data written to memory");
  endtask

  // Task to test program counter updates
  task test_program_counter();
    // Implement program counter tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check program counter updates
    if (program_counter !== expected_pc) $fatal(1, "[REQ_PROGRAM_COUNTER] FAIL: Incorrect program counter value");
  endtask

  // Task to test branch skip
  task test_branch_skip();
    // Implement branch skip tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check branch skip logic
    if (branch_condition !== expected_condition) $fatal(1, "[REQ_BRANCH_SKIP] FAIL: Incorrect branch skip behavior");
  endtask

  // Task to test interrupt handling
  task test_interrupt_handling();
    // Implement interrupt handling tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check interrupt handling logic
    if (interrupt_status !== expected_interrupt) $fatal(1, "[REQ_INTERRUPT_HANDLING] FAIL: Incorrect interrupt handling");
  endtask

  // Task to test stack operations
  task test_stack_operations();
    // Implement stack operations tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check stack operations
    if (stack_pointer !== expected_stack_pointer) $fatal(1, "[REQ_STACK_OPERATIONS] FAIL: Incorrect stack pointer value");
  endtask

  // Task to test watchdog timer
  task test_watchdog_timer();
    // Implement watchdog timer tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check watchdog timer behavior
    if (watchdog_status !== expected_watchdog) $fatal(1, "[REQ_WATCHDOG_TIMER] FAIL: Incorrect watchdog timer status");
  endtask

  // Task to test sleep mode
  task test_sleep_mode();
    // Implement sleep mode tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check sleep mode behavior
    if (sleep_status !== expected_sleep) $fatal(1, "[REQ_SLEEP_MODE] FAIL: Incorrect sleep mode status");
  endtask

  // Task to test special function registers
  task test_special_function_registers();
    // Implement SFR tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check SFR values
    if (sfr_value !== expected_sfr) $fatal(1, "[REQ_SPECIAL_FUNCTION_REGISTERS] FAIL: Incorrect SFR value");
  endtask

  // Task to test table operations
  task test_table_operations();
    // Implement table operations tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check table operation results
    if (table_result !== expected_table) $fatal(1, "[REQ_TABLE_OPERATIONS] FAIL: Incorrect table operation result");
  endtask

  // Task to test FSR operations
  task test_fsr_operations();
    // Implement FSR operations tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check FSR operations
    if (fsr_value !== expected_fsr) $fatal(1, "[REQ_FSR_OPERATIONS] FAIL: Incorrect FSR value");
  endtask

  // Task to test multiplication
  task test_multiply();
    // Implement multiplication tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check multiplication results
    if (multiply_result !== expected_multiply) $fatal(1, "[REQ_MULTIPLY] FAIL: Incorrect multiplication result");
  endtask

  // Task to test PRNG
  task test_prng();
    // Implement PRNG tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check PRNG output
    if (prng_value !== expected_prng) $fatal(1, "[REQ_PRNG] FAIL: Incorrect PRNG value");
  endtask

  // Task to test clock quarters
  task test_clock_quarters();
    // Implement clock quarters tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check clock quarter status
    if (quarter_status !== expected_quarter) $fatal(1, "[REQ_CLOCK_QUARTERS] FAIL: Incorrect clock quarter status");
  endtask

  // Task to test Wishbone sync
  task test_wishbone_sync();
    // Implement Wishbone sync tests
    // Add specific checks and expected values
    @(posedge clk_i);
    // Check Wishbone sync status
    if (wishbone_sync !== expected_sync) $fatal(1, "[REQ_WISHBONE_SYNC] FAIL: Incorrect Wishbone sync status");
  endtask

endmodule
