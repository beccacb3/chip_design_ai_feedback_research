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

  // Testbench stimulus
  initial begin
    // Initialize signals
    rst_i = 1;
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 2'b00;
    inte_i = 2'b00;

    // Reset sequence
    #10 rst_i = 0; // Release reset
    #10 rst_i = 1; // Assert reset again

    // Wait for DUT to stabilize
    #20;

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

    // Test branch and skip conditions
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
    // Assuming internal registers are accessible for checking
    // if (internal_register != expected_value) $fatal(1, "[REQ_RESET] FAIL: Internal register not initialized correctly");
  endtask

  // Task to test instruction fetch
  task test_instruction_fetch();
    @(posedge clk_i);
    // Simulate instruction fetch scenarios
    iwb_ack_i = 1; // Simulate acknowledgment from instruction memory
    // Drive inputs and check outputs
    // Example: Check if the address is driven correctly
    if (iwb_adr_o !== expected_address) $fatal(1, "[REQ_INSTRUCTION_FETCH] FAIL: Instruction fetch address mismatch");
    // Additional checks can be added here
  endtask

  // Task to test instruction decode
  task test_instruction_decode();
    @(posedge clk_i);
    // Simulate instruction decode scenarios
    // Drive inputs and check outputs
    // Example: Check if the control signals are generated correctly
    if (control_signal !== expected_control_signal) $fatal(1, "[REQ_INSTRUCTION_DECODE] FAIL: Instruction decode failed");
  endtask

  // Task to test operand fetch
  task test_operand_fetch();
    @(posedge clk_i);
    // Simulate operand fetch scenarios
    // Drive inputs and check outputs
    // Example: Check if operands are fetched correctly
    if (fetched_operand !== expected_operand) $fatal(1, "[REQ_OPERAND_FETCH] FAIL: Operand fetch failed");
  endtask

  // Task to test ALU execution
  task test_alu_execution();
    @(posedge clk_i);
    // Simulate ALU execution scenarios
    // Drive inputs and check outputs
    // Example: Check if ALU result is correct
    if (alu_result !== expected_result) $fatal(1, "[REQ_ALU_EXECUTION] FAIL: ALU execution failed");
  endtask

  // Task to test status flags
  task test_status_flags();
    @(posedge clk_i);
    // Simulate status flag scenarios
    // Drive inputs and check outputs
    // Example: Check if status flags are updated correctly
    if (status_flags !== expected_flags) $fatal(1, "[REQ_STATUS_FLAGS] FAIL: Status flags failed");
  endtask

  // Task to test data memory write
  task test_data_memory_write();
    @(posedge clk_i);
    // Simulate data memory write scenarios
    // Drive inputs and check outputs
    // Example: Check if data is written correctly
    if (dwb_dat_o !== expected_data) $fatal(1, "[REQ_DATA_MEMORY_WRITE] FAIL: Data memory write failed");
  endtask

  // Task to test program counter updates
  task test_program_counter();
    @(posedge clk_i);
    // Simulate program counter update scenarios
    // Drive inputs and check outputs
    // Example: Check if PC is updated correctly
    if (program_counter !== expected_pc) $fatal(1, "[REQ_PROGRAM_COUNTER] FAIL: Program counter update failed");
  endtask

  // Task to test branch and skip conditions
  task test_branch_skip();
    @(posedge clk_i);
    // Simulate branch and skip scenarios
    // Drive inputs and check outputs
    // Example: Check if branching occurs correctly
    if (branch_condition !== expected_branch) $fatal(1, "[REQ_BRANCH_SKIP] FAIL: Branch/skip failed");
  endtask

  // Task to test interrupt handling
  task test_interrupt_handling();
    @(posedge clk_i);
    // Simulate interrupt handling scenarios
    // Drive inputs and check outputs
    // Example: Check if interrupt is handled correctly
    if (interrupt_status !== expected_interrupt) $fatal(1, "[REQ_INTERRUPT_HANDLING] FAIL: Interrupt handling failed");
  endtask

  // Task to test stack operations
  task test_stack_operations();
    @(posedge clk_i);
    // Simulate stack operations scenarios
    // Drive inputs and check outputs
    // Example: Check if stack pointer is updated correctly
    if (stack_pointer !== expected_stack_pointer) $fatal(1, "[REQ_STACK_OPERATIONS] FAIL: Stack operations failed");
  endtask

  // Task to test watchdog timer
  task test_watchdog_timer();
    @(posedge clk_i);
    // Simulate watchdog timer scenarios
    // Drive inputs and check outputs
    // Example: Check if watchdog timer is functioning correctly
    if (watchdog_status !== expected_watchdog) $fatal(1, "[REQ_WATCHDOG_TIMER] FAIL: Watchdog timer failed");
  endtask

  // Task to test sleep mode
  task test_sleep_mode();
    @(posedge clk_i);
    // Simulate sleep mode scenarios
    // Drive inputs and check outputs
    // Example: Check if sleep mode is entered correctly
    if (sleep_status !== expected_sleep) $fatal(1, "[REQ_SLEEP_MODE] FAIL: Sleep mode failed");
  endtask

  // Task to test special function registers
  task test_special_function_registers();
    @(posedge clk_i);
    // Simulate SFR scenarios
    // Drive inputs and check outputs
    // Example: Check if SFRs are accessed correctly
    if (sfr_value !== expected_sfr) $fatal(1, "[REQ_SPECIAL_FUNCTION_REGISTERS] FAIL: SFR access failed");
  endtask

  // Task to test table operations
  task test_table_operations();
    @(posedge clk_i);
    // Simulate table operations scenarios
    // Drive inputs and check outputs
    // Example: Check if table operations are performed correctly
    if (table_result !== expected_table) $fatal(1, "[REQ_TABLE_OPERATIONS] FAIL: Table operations failed");
  endtask

  // Task to test FSR operations
  task test_fsr_operations();
    @(posedge clk_i);
    // Simulate FSR operations scenarios
    // Drive inputs and check outputs
    // Example: Check if FSR operations are performed correctly
    if (fsr_result !== expected_fsr) $fatal(1, "[REQ_FSR_OPERATIONS] FAIL: FSR operations failed");
  endtask

  // Task to test multiplication
  task test_multiply();
    @(posedge clk_i);
    // Simulate multiplication scenarios
    // Drive inputs and check outputs
    // Example: Check if multiplication result is correct
    if (multiply_result !== expected_multiply) $fatal(1, "[REQ_MULTIPLY] FAIL: Multiplication failed");
  endtask

  // Task to test PRNG
  task test_prng();
    @(posedge clk_i);
    // Simulate PRNG scenarios
    // Drive inputs and check outputs
    // Example: Check if PRNG value is correct
    if (prng_value !== expected_prng) $fatal(1, "[REQ_PRNG] FAIL: PRNG failed");
  endtask

  // Task to test clock quarters
  task test_clock_quarters();
    @(posedge clk_i);
    // Simulate clock quarter scenarios
    // Drive inputs and check outputs
    // Example: Check if clock quarters are generated correctly
    if (quarter_status !== expected_quarter) $fatal(1, "[REQ_CLOCK_QUARTERS] FAIL: Clock quarters failed");
  endtask

  // Task to test Wishbone sync
  task test_wishbone_sync();
    @(posedge clk_i);
    // Simulate Wishbone sync scenarios
    // Drive inputs and check outputs
    // Example: Check if Wishbone sync is functioning correctly
    if (sync_status !== expected_sync) $fatal(1, "[REQ_WISHBONE_SYNC] FAIL: Wishbone sync failed");
  endtask

endmodule
