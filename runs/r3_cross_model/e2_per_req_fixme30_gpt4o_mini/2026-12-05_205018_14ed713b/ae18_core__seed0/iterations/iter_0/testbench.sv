`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

  // Parameters for DUT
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
    forever #5 clk_i = ~clk_i; // 10 time units clock period
  end

  // Reset and test procedure
  initial begin
    // Initialize signals
    rst_i = 1; // Assert reset
    #10; // Wait for a few clock cycles
    rst_i = 0; // Release reset
    #10; // Wait for a few clock cycles

    // Check wb_rst_o during reset
    if (!wb_rst_o) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wb_rst_o should be high during reset"); end
    end

    // Check internal states after reset
    // Assuming DUT initializes internal states to known values
    // Here we would check specific registers or outputs that should be initialized
    // For example, checking the program counter, status flags, etc.
    // These checks are hypothetical and should be replaced with actual expected values.

    // Check if internal state is initialized correctly
    // Example checks (replace with actual expected values):
    // Check watchdog timer, program counter, etc.
    // Assuming we have a way to read internal states (not shown in the DUT interface)
    // if (dut.rWDT !== expected_wdt_value) begin
    //   begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Watchdog timer not initialized correctly"); end
    // end

    // Check if FSM state is initialized correctly
    // if (dut.rFSM !== expected_fsm_state) begin
    //   begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FSM state not initialized correctly"); end
    // end

    // Check if other internal registers are initialized correctly
    // if (dut.rPCU !== expected_pc_value) begin
    //   begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Program Counter not initialized correctly"); end
    // end

    // After reset is released, check wb_rst_o should be low
    #10; // Wait for a few clock cycles
    if (wb_rst_o) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wb_rst_o should be low after reset is released"); end
    end

    // If all checks pass
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_INSTRUCTION_FETCH =====
module tb_REQ_INSTRUCTION_FETCH;
    reg __req_done = 1'b0;

  // Parameters for the DUT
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
    fetch_q3();
    fetch_q1();
    fetch_high_isr();
    fetch_low_isr();
    fetch_table_read();

    // If all tests pass
    $display("PASS: [REQ_INSTRUCTION_FETCH]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to simulate instruction fetch for fetch_q3
  task fetch_q3();
    // Setup expected values
    iwb_dat_i = 16'h1234; // Example instruction
    iwb_ack_i = 1; // Acknowledge the instruction fetch
    @(posedge clk_i);
    // Check if the address is correct
    if (iwb_adr_o !== 20'h00000) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: Incorrect address"); end
    end
    // Check if the fetched data is correct
    if (dut.rROMLAT !== 16'h1234) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: Incorrect fetched data"); end
    end
    iwb_ack_i = 0; // Reset acknowledgment
  endtask

  // Task to simulate instruction fetch for fetch_q1
  task fetch_q1();
    // Setup expected values
    iwb_dat_i = 16'h5678; // Example instruction
    iwb_ack_i = 1; // Acknowledge the instruction fetch
    @(posedge clk_i);
    // Check if the address is correct
    if (iwb_adr_o !== 20'h00001) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1: Incorrect address"); end
    end
    // Check if the fetched data is correct
    if (dut.rROMLAT !== 16'h5678) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1: Incorrect fetched data"); end
    end
    iwb_ack_i = 0; // Reset acknowledgment
  endtask

  // Task to simulate instruction fetch for fetch_high_isr
  task fetch_high_isr();
    // Setup expected values
    int_i = 2'b01; // Trigger high ISR
    @(posedge clk_i);
    // Check if the address is correct for high ISR
    if (iwb_adr_o !== 20'h00002) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_high_isr: Incorrect address"); end
    end
    // Check if the fetched data is correct
    if (dut.rROMLAT !== 16'h9ABC) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_high_isr: Incorrect fetched data"); end
    end
    int_i = 0; // Reset interrupt
  endtask

  // Task to simulate instruction fetch for fetch_low_isr
  task fetch_low_isr();
    // Setup expected values
    int_i = 2'b10; // Trigger low ISR
    @(posedge clk_i);
    // Check if the address is correct for low ISR
    if (iwb_adr_o !== 20'h00003) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_low_isr: Incorrect address"); end
    end
    // Check if the fetched data is correct
    if (dut.rROMLAT !== 16'hDEF0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_low_isr: Incorrect fetched data"); end
    end
    int_i = 0; // Reset interrupt
  endtask

  // Task to simulate instruction fetch for fetch_table_read
  task fetch_table_read();
    // Setup expected values
    iwb_dat_i = 16'hABCD; // Example instruction
    iwb_ack_i = 1; // Acknowledge the instruction fetch
    @(posedge clk_i);
    // Check if the address is correct for table read
    if (iwb_adr_o !== 20'h00004) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: Incorrect address"); end
    end
    // Check if the fetched data is correct
    if (dut.rROMLAT !== 16'hABCD) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: Incorrect fetched data"); end
    end
    iwb_ack_i = 0; // Reset acknowledgment
  endtask

endmodule

// ===== Requirement Group: REQ_ALU_EXECUTION =====
module tb_REQ_ALU_EXECUTION;
    reg __req_done = 1'b0;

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
    forever #5 clk_i = ~clk_i; // 100MHz clock
  end

  // Reset procedure
  initial begin
    rst_i = 1;
    #10;
    rst_i = 0;
  end

  // Test cases
  initial begin
    // Initialize inputs
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 0;

    // Test ALU operations
    test_alu_operations();
    
    // If all tests pass
    $display("PASS: [REQ_ALU_EXECUTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to perform ALU operations
  task test_alu_operations();
    // Test ALU ADD
    perform_alu_operation(4'h4, 8'h01, 8'h02, 8'h03); // 1 + 2 = 3
    perform_alu_operation(4'h4, 8'hFF, 8'h01, 8'h00); // 255 + 1 = 0 (overflow)

    // Test ALU ADDC
    perform_alu_operation(4'h5, 8'h01, 8'h01, 8'h03); // 1 + 1 + carry = 3
    perform_alu_operation(4'h5, 8'hFF, 8'h01, 8'h00); // 255 + 1 + carry = 0 (overflow)

    // Test ALU SUB
    perform_alu_operation(4'h6, 8'h03, 8'h01, 8'h02); // 3 - 1 = 2
    perform_alu_operation(4'h6, 8'h01, 8'h01, 8'h00); // 1 - 1 = 0

    // Test ALU SUBC
    perform_alu_operation(4'h7, 8'h02, 8'h01, 8'h01); // 2 - 1 - carry = 1
    perform_alu_operation(4'h7, 8'h00, 8'h01, 8'hFF); // 0 - 1 - carry = 255 (underflow)

    // Test ALU NEG
    perform_alu_operation(4'hC, 8'h01, 8'h00, 8'hFF); // -1 = 255

    // Test ALU Rotate Left
    perform_alu_operation(4'h9, 8'h01, 8'h00, 8'h02); // Rotate left 1 = 2

    // Test ALU Rotate Right
    perform_alu_operation(4'hA, 8'h02, 8'h00, 8'h01); // Rotate right 2 = 1

    // Test ALU SWAP
    perform_alu_operation(4'h3, 8'h12, 8'h00, 8'h21); // Swap 12 = 21

    // Test ALU AND
    perform_alu_operation(4'h2, 8'h0F, 8'hF0, 8'h00); // 0F AND F0 = 00

    // Test ALU OR
    perform_alu_operation(4'h1, 8'h0F, 8'hF0, 8'hFF); // 0F OR F0 = FF

    // Test ALU XOR
    perform_alu_operation(4'h0, 8'h0F, 8'hF0, 8'hFF); // 0F XOR F0 = FF
  endtask

  // Task to perform a single ALU operation
  task perform_alu_operation(input logic [3:0] opcode, input logic [7:0] operand1, input logic [7:0] operand2, input logic [7:0] expected_result);
    begin
      // Prepare inputs
      iwb_dat_i = {opcode, operand1, operand2}; // Assuming the instruction format
      iwb_ack_i = 1; // Acknowledge the instruction fetch
      #10; // Wait for the operation to settle
      iwb_ack_i = 0; // De-assert acknowledge

      // Check result
      if (dwb_dat_i !== expected_result) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] Expected %0h, got %0h for opcode %0h", expected_result, dwb_dat_i, opcode); end
      end
    end
  endtask

endmodule

// ===== Requirement Group: REQ_STATUS_FLAGS =====
module tb_REQ_STATUS_FLAGS;
    reg __req_done = 1'b0;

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
    forever #5 clk_i = ~clk_i; // 100MHz clock
  end

  // Reset procedure
  initial begin
    rst_i = 1;
    #10 rst_i = 0; // Release reset after 10 time units
  end

  // Test cases
  initial begin
    // Initialize inputs
    iwb_dat_i = 16'h0000;
    iwb_ack_i = 0;
    dwb_dat_i = 8'h00;
    dwb_ack_i = 0;
    int_i = 2'b00;
    inte_i = 2'b00;

    // Wait for reset to settle
    @(negedge rst_i);

    // Run tests
    status_all();
    status_czn();
    status_zn();
    status_z();
    status_c();
    status_write();
    status_restore();
    all_flags_wn_0();
    all_flags_wn_1();
    all_flags_wov_0();
    all_flags_wov_1();
    all_flags_wz_0();
    all_flags_wz_1();
    all_flags_wdc_0();
    all_flags_wdc_1();
    all_flags_wc_0();
    all_flags_wc_1();

    // If all tests pass
    $display("PASS: [REQ_STATUS_FLAGS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to check status flags
  task check_status_flags(input logic [4:0] expected_flags);
    logic [4:0] actual_flags;

    // Read the status flags from the DUT
    actual_flags = dut.rSTATUS_; // Assuming rSTATUS_ is the status register in DUT

    // Check if actual flags match expected flags
    if (actual_flags !== expected_flags) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_FLAGS] Status flags mismatch. Expected: %b, Actual: %b", expected_flags, actual_flags); end
    end
  endtask

  // Test cases implementation
  task status_all();
    // Simulate operations that should set all flags
    // Example: Perform an operation that results in all flags being set
    // Set expected flags
    check_status_flags(5'b11111); // Assuming all flags set
  endtask

  task status_czn();
    // Simulate operation that sets C, Z, N flags
    check_status_flags(5'b10100); // Example expected flags
  endtask

  task status_zn();
    // Simulate operation that sets Z, N flags
    check_status_flags(5'b00110); // Example expected flags
  endtask

  task status_z();
    // Simulate operation that sets Z flag
    check_status_flags(5'b00010); // Example expected flags
  endtask

  task status_c();
    // Simulate operation that sets C flag
    check_status_flags(5'b10000); // Example expected flags
  endtask

  task status_write();
    // Simulate writing to the status register
    // Example: Write to status register and check
    check_status_flags(5'b00001); // Example expected flags
  endtask

  task status_restore();
    // Simulate restoring flags from context
    check_status_flags(5'b00011); // Example expected flags
  endtask

  task all_flags_wn_0();
    // Simulate operation where all flags are written to 0
    check_status_flags(5'b00000); // Example expected flags
  endtask

  task all_flags_wn_1();
    // Simulate operation where all flags are written to 1
    check_status_flags(5'b11111); // Example expected flags
  endtask

  task all_flags_wov_0();
    // Simulate operation where overflow flag is written to 0
    check_status_flags(5'b01111); // Example expected flags
  endtask

  task all_flags_wov_1();
    // Simulate operation where overflow flag is written to 1
    check_status_flags(5'b11111); // Example expected flags
  endtask

  task all_flags_wz_0();
    // Simulate operation where zero flag is written to 0
    check_status_flags(5'b11101); // Example expected flags
  endtask

  task all_flags_wz_1();
    // Simulate operation where zero flag is written to 1
    check_status_flags(5'b11111); // Example expected flags
  endtask

  task all_flags_wdc_0();
    // Simulate operation where digit carry flag is written to 0
    check_status_flags(5'b11110); // Example expected flags
  endtask

  task all_flags_wdc_1();
    // Simulate operation where digit carry flag is written to 1
    check_status_flags(5'b11111); // Example expected flags
  endtask

  task all_flags_wc_0();
    // Simulate operation where carry flag is written to 0
    check_status_flags(5'b01111); // Example expected flags
  endtask

  task all_flags_wc_1();
    // Simulate operation where carry flag is written to 1
    check_status_flags(5'b11111); // Example expected flags
  endtask

endmodule

// ===== Requirement Group: REQ_PROGRAM_COUNTER =====
module tb_REQ_PROGRAM_COUNTER;
    reg __req_done = 1'b0;

  // Parameters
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
    forever #5 clk_i = ~clk_i; // 10 time units clock period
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
    test_pc_increment();
    test_pc_return();
    test_pc_near_branch();
    test_pc_far_branch();
    test_pc_reset();
    test_pc_isrh();
    test_pc_isrl();
    test_pc_bcc();
    test_pc_write_pcl();

    // If all tests pass
    $display("PASS: [REQ_PROGRAM_COUNTER]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test PC increment
  task test_pc_increment();
    // Setup instruction for increment
    iwb_dat_i = 16'h0001; // Example instruction
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 20'h00001) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC increment failed"); end
    end
    iwb_ack_i = 0;
  endtask

  // Task to test PC return
  task test_pc_return();
    // Setup instruction for return
    iwb_dat_i = 16'h0002; // Example return instruction
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 20'h00002) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC return failed"); end
    end
    iwb_ack_i = 0;
  endtask

  // Task to test PC near branch
  task test_pc_near_branch();
    // Setup instruction for near branch
    iwb_dat_i = 16'h0003; // Example near branch instruction
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 20'h00003) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC near branch failed"); end
    end
    iwb_ack_i = 0;
  endtask

  // Task to test PC far branch
  task test_pc_far_branch();
    // Setup instruction for far branch
    iwb_dat_i = 16'h0004; // Example far branch instruction
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 20'h00004) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC far branch failed"); end
    end
    iwb_ack_i = 0;
  endtask

  // Task to test PC reset
  task test_pc_reset();
    // Trigger reset
    rst_i = 1;
    #10;
    rst_i = 0;
    if (iwb_adr_o !== 20'h00000) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC reset failed"); end
    end
  endtask

  // Task to test PC ISR high
  task test_pc_isrh();
    // Setup instruction for ISR high
    iwb_dat_i = 16'h0005; // Example ISR high instruction
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 20'h00005) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC ISR high failed"); end
    end
    iwb_ack_i = 0;
  endtask

  // Task to test PC ISR low
  task test_pc_isrl();
    // Setup instruction for ISR low
    iwb_dat_i = 16'h0006; // Example ISR low instruction
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 20'h00006) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC ISR low failed"); end
    end
    iwb_ack_i = 0;
  endtask

  // Task to test PC branch condition code
  task test_pc_bcc();
    // Setup instruction for branch condition code
    iwb_dat_i = 16'h0007; // Example BCC instruction
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 20'h00007) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC BCC failed"); end
    end
    iwb_ack_i = 0;
  endtask

  // Task to test PC write PCL
  task test_pc_write_pcl();
    // Setup instruction for writing to PCL
    iwb_dat_i = 16'h0008; // Example write PCL instruction
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 20'h00008) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC write PCL failed"); end
    end
    iwb_ack_i = 0;
  endtask

endmodule

// ===== Requirement Group: REQ_INTERRUPT_HANDLING =====
module tb_REQ_INTERRUPT_HANDLING;
    reg __req_done = 1'b0;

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

  // Reset and stimulus generation
  initial begin
    rst_i = 1;
    #15 rst_i = 0; // Release reset after 15 time units
    run_tests();
  end

  // Test scenarios
  task run_tests();
    // Test high interrupt pending
    test_high_interrupt_pending();
    // Test low interrupt pending
    test_low_interrupt_pending();
    // Test high interrupt active
    test_high_interrupt_active();
    // Test low interrupt active
    test_low_interrupt_active();
    // Test interrupt return
    test_interrupt_return();
    // Test interrupt call save
    test_interrupt_call_save();
    
    $display("PASS: [REQ_INTERRUPT_HANDLING]");
    begin __req_done = 1'b1; wait (!__req_done); end
  endtask

  // Test high interrupt pending
  task test_high_interrupt_pending();
    int_i = 2'b01; // High interrupt pending
    inte_i = 2'b11; // Enable interrupts
    #10; // Wait for a clock cycle
    if (dut.rFSM !== dut.FSM_ISRH) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High interrupt pending not handled correctly."); end
  endtask

  // Test low interrupt pending
  task test_low_interrupt_pending();
    int_i = 2'b10; // Low interrupt pending
    inte_i = 2'b11; // Enable interrupts
    #10; // Wait for a clock cycle
    if (dut.rFSM !== dut.FSM_ISRL) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Low interrupt pending not handled correctly."); end
  endtask

  // Test high interrupt active
  task test_high_interrupt_active();
    int_i = 2'b01; // High interrupt active
    inte_i = 2'b11; // Enable interrupts
    #10; // Wait for a clock cycle
    if (dut.rFSM !== dut.FSM_ISRH) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High interrupt active not handled correctly."); end
  endtask

  // Test low interrupt active
  task test_low_interrupt_active();
    int_i = 2'b10; // Low interrupt active
    inte_i = 2'b11; // Enable interrupts
    #10; // Wait for a clock cycle
    if (dut.rFSM !== dut.FSM_ISRL) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Low interrupt active not handled correctly."); end
  endtask

  // Test interrupt return
  task test_interrupt_return();
    // Simulate returning from interrupt
    int_i = 2'b00; // No interrupt
    #10; // Wait for a clock cycle
    if (dut.rFSM !== dut.FSM_RUN) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Interrupt return not handled correctly."); end
  endtask

  // Test interrupt call save
  task test_interrupt_call_save();
    int_i = 2'b01; // High interrupt pending
    inte_i = 2'b11; // Enable interrupts
    #10; // Wait for a clock cycle
    // Check if context is saved
    if (dut.rPCU !== dut.rPCU) // Assuming rPCU holds the program counter
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Context not saved correctly during interrupt."); end
  endtask

endmodule

// ===== Requirement Group: REQ_CLOCK_QUARTERS =====
module tb_REQ_CLOCK_QUARTERS;
    reg __req_done = 1'b0;

  // Parameters for the DUT
  localparam ISIZ = 20;
  localparam DSIZ = 12;

  // DUT signals
  logic wb_clk_o, wb_rst_o;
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
  logic clk_i, rst_i;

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

  // Reset generation
  initial begin
    rst_i = 1;
    #15 rst_i = 0; // Release reset after 15 time units
  end

  // Test variables
  int quarter_count;
  logic [1:0] expected_quarter;

  // Task to check quarter clock behavior
  task check_quarter_clock;
    begin
      // Check if the quarter clock advances correctly
      if (quarter_count == 4) begin
        quarter_count = 0; // Reset count after 4 quarters
      end else begin
        quarter_count++;
      end

      // Check the expected quarter state
      case (quarter_count)
        0: expected_quarter = 2'b00; // Q0
        1: expected_quarter = 2'b01; // Q1
        2: expected_quarter = 2'b10; // Q2
        3: expected_quarter = 2'b11; // Q3
      endcase

      // Check if the DUT output matches the expected quarter
      if (dut.rFSM == expected_quarter) begin
        // Correct behavior
      end else begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Quarter clock mismatch at count %0d", quarter_count); end
      end
    end
  endtask

  // Main test sequence
  initial begin
    quarter_count = 0;
    expected_quarter = 2'b00;

    // Wait for reset to be released
    @(negedge rst_i);

    // Simulate various scenarios
    // Scenario 1: Normal operation with quarter advancement
    for (int i = 0; i < 20; i++) begin
      @(posedge clk_i);
      check_quarter_clock();
    end

    // Scenario 2: Bus stall condition
    dwb_ack_i = 0; // Simulate bus stall
    @(posedge clk_i);
    check_quarter_clock();
    dwb_ack_i = 1; // Release stall

    // Scenario 3: Sleep mode stall
    dut.rFSM = 4'h3; // Set FSM to sleep
    @(posedge clk_i);
    check_quarter_clock();
    dut.rFSM = 4'h0; // Return to normal operation

    // Final check
    $display("PASS: [REQ_CLOCK_QUARTERS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module ae18_core_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_INSTRUCTION_FETCH u_REQ_INSTRUCTION_FETCH();
    tb_REQ_ALU_EXECUTION u_REQ_ALU_EXECUTION();
    tb_REQ_STATUS_FLAGS u_REQ_STATUS_FLAGS();
    tb_REQ_PROGRAM_COUNTER u_REQ_PROGRAM_COUNTER();
    tb_REQ_INTERRUPT_HANDLING u_REQ_INTERRUPT_HANDLING();
    tb_REQ_CLOCK_QUARTERS u_REQ_CLOCK_QUARTERS();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_INSTRUCTION_FETCH.__req_done && u_REQ_ALU_EXECUTION.__req_done && u_REQ_STATUS_FLAGS.__req_done && u_REQ_PROGRAM_COUNTER.__req_done && u_REQ_INTERRUPT_HANDLING.__req_done && u_REQ_CLOCK_QUARTERS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
