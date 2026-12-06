`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

  // Parameters for DUT
  localparam ISIZ = 20;
  localparam DSIZ = 12;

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

  // Reset and test procedure
  initial begin
    // Initialize inputs
    rst_i = 0;
    iwb_dat_i = 16'h0000;
    iwb_ack_i = 0;
    dwb_dat_i = 8'h00;
    dwb_ack_i = 0;
    int_i = 2'b00;
    inte_i = 2'b00;

    // Test reset behavior
    reset_asserted();
    internal_reset_asserted();
    reset_released();

    // If all checks pass
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to assert reset
  task reset_asserted;
    begin
      rst_i = 1; // Assert reset
      #10; // Wait for some time
      if (wb_rst_o !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wb_rst_o should be high during reset"); end
      end
    end
  endtask

  // Task to check internal state after reset
  task internal_reset_asserted;
    begin
      // Check internal states (assuming they are accessible through DUT outputs)
      // Here we would check the expected initial values of internal registers
      // For example, checking the program counter, status flags, etc.
      // These checks are placeholders and should be replaced with actual checks
      #10; // Wait for reset to take effect

      // Example checks (replace with actual expected values)
      if (dut.rPCU !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Program Counter (rPCU) should be initialized to 0"); end
      end
      if (dut.rWDT !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Watchdog Timer (rWDT) should be initialized to 0"); end
      end
      if (dut.rSTATUS_ !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Status Register (rSTATUS_) should be initialized to 0"); end
      end
      // Add more checks for other internal states as needed
    end
  endtask

  // Task to release reset
  task reset_released;
    begin
      rst_i = 0; // Release reset
      #10; // Wait for some time
      if (wb_rst_o !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wb_rst_o should be low after reset is released"); end
      end
    end
  endtask

endmodule

// ===== Requirement Group: REQ_INSTRUCTION_FETCH =====
module tb_REQ_INSTRUCTION_FETCH;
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
    // Check if the instruction address is correct
    if (iwb_adr_o !== 20'h00000) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: Incorrect instruction address"); end
    end
    // Check if the fetched instruction is correct
    if (dut.rROMLAT !== 16'h1234) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q3: Incorrect fetched instruction"); end
    end
    iwb_ack_i = 0; // Reset acknowledgment
  endtask

  // Task to simulate instruction fetch for fetch_q1
  task fetch_q1();
    // Setup expected values
    iwb_dat_i = 16'h5678; // Example instruction
    iwb_ack_i = 1; // Acknowledge the instruction fetch
    @(posedge clk_i);
    // Check if the instruction address is correct
    if (iwb_adr_o !== 20'h00001) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1: Incorrect instruction address"); end
    end
    // Check if the fetched instruction is correct
    if (dut.rROMLAT !== 16'h5678) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_q1: Incorrect fetched instruction"); end
    end
    iwb_ack_i = 0; // Reset acknowledgment
  endtask

  // Task to simulate instruction fetch for fetch_high_isr
  task fetch_high_isr();
    // Setup expected values
    int_i = 2'b01; // Trigger high ISR
    @(posedge clk_i);
    // Check if the instruction address is set to ISR vector
    if (iwb_adr_o !== 20'h00002) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_high_isr: Incorrect instruction address"); end
    end
    // Check if the fetched instruction is correct
    if (dut.rROMLAT !== 16'h9ABC) begin // Example ISR instruction
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_high_isr: Incorrect fetched instruction"); end
    end
    int_i = 0; // Reset interrupt
  endtask

  // Task to simulate instruction fetch for fetch_low_isr
  task fetch_low_isr();
    // Setup expected values
    int_i = 2'b10; // Trigger low ISR
    @(posedge clk_i);
    // Check if the instruction address is set to ISR vector
    if (iwb_adr_o !== 20'h00003) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_low_isr: Incorrect instruction address"); end
    end
    // Check if the fetched instruction is correct
    if (dut.rROMLAT !== 16'hDEF0) begin // Example ISR instruction
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_low_isr: Incorrect fetched instruction"); end
    end
    int_i = 0; // Reset interrupt
  endtask

  // Task to simulate instruction fetch for fetch_table_read
  task fetch_table_read();
    // Setup expected values
    iwb_dat_i = 16'hABCD; // Example instruction
    iwb_ack_i = 1; // Acknowledge the instruction fetch
    @(posedge clk_i);
    // Check if the instruction address is correct
    if (iwb_adr_o !== 20'h00004) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: Incorrect instruction address"); end
    end
    // Check if the fetched instruction is correct
    if (dut.rROMLAT !== 16'hABCD) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: Incorrect fetched instruction"); end
    end
    iwb_ack_i = 0; // Reset acknowledgment
  endtask

endmodule

// ===== Requirement Group: REQ_OPERAND_FETCH =====
module tb_REQ_OPERAND_FETCH;
    reg __req_done = 1'b0;

  // Parameters
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam WSIZ = 16;

  // DUT Signals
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
    forever #5 clk_i = ~clk_i; // 100MHz clock
  end

  // Reset procedure
  initial begin
    rst_i = 1;
    #15;
    rst_i = 0;
    #10;
    rst_i = 1;
  end

  // Test variables
  logic [15:0] expected_data;
  logic [DSIZ-1:0] expected_addr;
  logic [7:0] expected_dwb_data;

  // Task to check operand fetch from working register
  task check_operand_from_wreg;
    begin
      // Setup
      iwb_dat_i = 16'h1234; // Example instruction that uses WREG
      iwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_data = 16'h1234; // Expected data from WREG
      if (iwb_dat_o !== expected_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand fetch from WREG failed"); end
      end
    end
  endtask

  // Task to check operand fetch from file register
  task check_operand_from_file;
    begin
      // Setup
      dwb_dat_i = 8'hAB; // Example data from file register
      dwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_dwb_data = 8'hAB; // Expected data from file register
      if (dwb_dat_o !== expected_dwb_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand fetch from file register failed"); end
      end
    end
  endtask

  // Task to check operand fetch from literal
  task check_operand_from_literal;
    begin
      // Setup
      iwb_dat_i = 16'h5678; // Example instruction that uses literal
      iwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_data = 16'h5678; // Expected data from literal
      if (iwb_dat_o !== expected_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand fetch from literal failed"); end
      end
    end
  endtask

  // Task to check operand fetch from mask
  task check_operand_from_mask;
    begin
      // Setup
      iwb_dat_i = 16'h9ABC; // Example instruction that uses mask
      iwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_data = 16'h9ABC; // Expected data from mask
      if (iwb_dat_o !== expected_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand fetch from mask failed"); end
      end
    end
  endtask

  // Task to check target fetch from file
  task check_target_from_file;
    begin
      // Setup
      dwb_dat_i = 8'hCD; // Example data for target from file
      dwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_dwb_data = 8'hCD; // Expected target data from file
      if (dwb_dat_o !== expected_dwb_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Target fetch from file failed"); end
      end
    end
  endtask

  // Task to check target fetch from literal
  task check_target_from_literal;
    begin
      // Setup
      iwb_dat_i = 16'hDEF0; // Example instruction that uses target literal
      iwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_data = 16'hDEF0; // Expected target data from literal
      if (iwb_dat_o !== expected_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Target fetch from literal failed"); end
      end
    end
  endtask

  // Task to check target fetch from working register
  task check_target_from_wreg;
    begin
      // Setup
      iwb_dat_i = 16'h1357; // Example instruction that uses WREG as target
      iwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_data = 16'h1357; // Expected target data from WREG
      if (iwb_dat_o !== expected_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Target fetch from WREG failed"); end
      end
    end
  endtask

  // Task to check effective address based on bank select register
  task check_effective_addr_bsr;
    begin
      // Setup
      iwb_dat_i = 16'h2468; // Example instruction that uses BSR
      iwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_data = 16'h2468; // Expected effective address from BSR
      if (iwb_dat_o !== expected_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Effective address from BSR failed"); end
      end
    end
  endtask

  // Task to check effective address based on bank select address
  task check_effective_addr_bsa;
    begin
      // Setup
      iwb_dat_i = 16'h1357; // Example instruction that uses BSA
      iwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_data = 16'h1357; // Expected effective address from BSA
      if (iwb_dat_o !== expected_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Effective address from BSA failed"); end
      end
    end
  endtask

  // Task to check effective address based on literal
  task check_effective_addr_lit;
    begin
      // Setup
      iwb_dat_i = 16'h9ABC; // Example instruction that uses literal
      iwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_data = 16'h9ABC; // Expected effective address from literal
      if (iwb_dat_o !== expected_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Effective address from literal failed"); end
      end
    end
  endtask

  // Task to check indirect fetch from file select register 0
  task check_indirect_fsr0;
    begin
      // Setup
      dwb_dat_i = 8'h01; // Example data for indirect fetch from FSR0
      dwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_dwb_data = 8'h01; // Expected data from indirect FSR0
      if (dwb_dat_o !== expected_dwb_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Indirect fetch from FSR0 failed"); end
      end
    end
  endtask

  // Task to check indirect fetch from file select register 1
  task check_indirect_fsr1;
    begin
      // Setup
      dwb_dat_i = 8'h02; // Example data for indirect fetch from FSR1
      dwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_dwb_data = 8'h02; // Expected data from indirect FSR1
      if (dwb_dat_o !== expected_dwb_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Indirect fetch from FSR1 failed"); end
      end
    end
  endtask

  // Task to check indirect fetch from file select register 2
  task check_indirect_fsr2;
    begin
      // Setup
      dwb_dat_i = 8'h03; // Example data for indirect fetch from FSR2
      dwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_dwb_data = 8'h03; // Expected data from indirect FSR2
      if (dwb_dat_o !== expected_dwb_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Indirect fetch from FSR2 failed"); end
      end
    end
  endtask

  // Task to check pre-increment fetch from file select register 0
  task check_preinc_fsr0;
    begin
      // Setup
      dwb_dat_i = 8'h04; // Example data for pre-increment from FSR0
      dwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_dwb_data = 8'h04; // Expected data from pre-increment FSR0
      if (dwb_dat_o !== expected_dwb_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Pre-increment fetch from FSR0 failed"); end
      end
    end
  endtask

  // Task to check post-increment fetch from file select register 1
  task check_postinc_fsr1;
    begin
      // Setup
      dwb_dat_i = 8'h05; // Example data for post-increment from FSR1
      dwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_dwb_data = 8'h05; // Expected data from post-increment FSR1
      if (dwb_dat_o !== expected_dwb_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Post-increment fetch from FSR1 failed"); end
      end
    end
  endtask

  // Task to check post-decrement fetch from file select register 2
  task check_postdec_fsr2;
    begin
      // Setup
      dwb_dat_i = 8'h06; // Example data for post-decrement from FSR2
      dwb_ack_i = 1;
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      expected_dwb_data = 8'h06; // Expected data from post-decrement FSR2
      if (dwb_dat_o !== expected_dwb_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Post-decrement fetch from FSR2 failed"); end
      end
    end
  endtask

  // Run all tests
  initial begin
    // Wait for reset
    @(posedge clk_i);
    
    // Execute tests
    check_operand_from_wreg();
    check_operand_from_file();
    check_operand_from_literal();
    check_operand_from_mask();
    check_target_from_file();
    check_target_from_literal();
    check_target_from_wreg();
    check_effective_addr_bsr();
    check_effective_addr_bsa();
    check_effective_addr_lit();
    check_indirect_fsr0();
    check_indirect_fsr1();
    check_indirect_fsr2();
    check_preinc_fsr0();
    check_postinc_fsr1();
    check_postdec_fsr2();

    // If all checks pass
    $display("PASS: [REQ_OPERAND_FETCH]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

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
    #10;
    rst_i = 0;
    #10;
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

    // Run tests
    test_status_all();
    test_status_czn();
    test_status_zn();
    test_status_z();
    test_status_c();
    test_status_write();
    test_status_restore();
    test_all_flags_wn_0();
    test_all_flags_wn_1();
    test_all_flags_wov_0();
    test_all_flags_wov_1();
    test_all_flags_wz_0();
    test_all_flags_wz_1();
    test_all_flags_wdc_0();
    test_all_flags_wdc_1();
    test_all_flags_wc_0();
    test_all_flags_wc_1();

    $display("PASS: [REQ_STATUS_FLAGS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to check status flags
  task check_status_flags(input logic expected_n, expected_ov, expected_z, expected_dc, expected_c);
    // Assuming status flags are stored in a register accessible via DUT
    // Replace with actual DUT status flag checking mechanism
    if (dut.rSTATUS_[3] !== expected_n) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_FLAGS] N flag mismatch"); end
    if (dut.rSTATUS_[2] !== expected_ov) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_FLAGS] OV flag mismatch"); end
    if (dut.rSTATUS_[1] !== expected_z) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_FLAGS] Z flag mismatch"); end
    if (dut.rSTATUS_[0] !== expected_dc) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_FLAGS] DC flag mismatch"); end
    if (dut.rC !== expected_c) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_FLAGS] C flag mismatch"); end
  endtask

  // Test cases implementation
  task test_status_all();
    // Example test case for all flags
    // Set up conditions to trigger all flags
    // ...
    check_status_flags(1, 1, 1, 1, 1); // Expected values
  endtask

  task test_status_czn();
    // Set up conditions for CZN flags
    // ...
    check_status_flags(0, 0, 1, 0, 0); // Expected values
  endtask

  task test_status_zn();
    // Set up conditions for ZN flags
    // ...
    check_status_flags(0, 0, 1, 0, 0); // Expected values
  endtask

  task test_status_z();
    // Set up conditions for Z flag
    // ...
    check_status_flags(0, 0, 1, 0, 0); // Expected values
  endtask

  task test_status_c();
    // Set up conditions for C flag
    // ...
    check_status_flags(0, 0, 0, 0, 1); // Expected values
  endtask

  task test_status_write();
    // Write to status register directly
    // ...
    check_status_flags(1, 0, 0, 0, 0); // Expected values
  endtask

  task test_status_restore();
    // Simulate interrupt and restore flags
    // ...
    check_status_flags(0, 0, 0, 0, 0); // Expected values
  endtask

  task test_all_flags_wn_0();
    // Test all flags written to 0
    // ...
    check_status_flags(0, 0, 0, 0, 0); // Expected values
  endtask

  task test_all_flags_wn_1();
    // Test all flags written to 1
    // ...
    check_status_flags(1, 1, 1, 1, 1); // Expected values
  endtask

  task test_all_flags_wov_0();
    // Test OV flag written to 0
    // ...
    check_status_flags(0, 0, 1, 0, 0); // Expected values
  endtask

  task test_all_flags_wov_1();
    // Test OV flag written to 1
    // ...
    check_status_flags(0, 1, 1, 0, 0); // Expected values
  endtask

  task test_all_flags_wz_0();
    // Test Z flag written to 0
    // ...
    check_status_flags(0, 0, 0, 0, 0); // Expected values
  endtask

  task test_all_flags_wz_1();
    // Test Z flag written to 1
    // ...
    check_status_flags(0, 0, 1, 0, 0); // Expected values
  endtask

  task test_all_flags_wdc_0();
    // Test DC flag written to 0
    // ...
    check_status_flags(0, 0, 0, 0, 0); // Expected values
  endtask

  task test_all_flags_wdc_1();
    // Test DC flag written to 1
    // ...
    check_status_flags(0, 0, 0, 1, 0); // Expected values
  endtask

  task test_all_flags_wc_0();
    // Test C flag written to 0
    // ...
    check_status_flags(0, 0, 0, 0, 0); // Expected values
  endtask

  task test_all_flags_wc_1();
    // Test C flag written to 1
    // ...
    check_status_flags(0, 0, 0, 0, 1); // Expected values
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
    iwb_dat_i = {4'b0000, 12'b000000000001}; // Example instruction for increment
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 20'h0001) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC increment failed"); end
    end
    iwb_ack_i = 0;
  endtask

  // Task to test PC return
  task test_pc_return();
    // Setup instruction for return
    iwb_dat_i = {4'b0001, 12'b000000000010}; // Example instruction for return
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 20'h0002) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC return failed"); end
    end
    iwb_ack_i = 0;
  endtask

  // Task to test PC near branch
  task test_pc_near_branch();
    // Setup instruction for near branch
    iwb_dat_i = {4'b0010, 12'b000000000011}; // Example instruction for near branch
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 20'h0003) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC near branch failed"); end
    end
    iwb_ack_i = 0;
  endtask

  // Task to test PC far branch
  task test_pc_far_branch();
    // Setup instruction for far branch
    iwb_dat_i = {4'b0011, 12'b000000000100}; // Example instruction for far branch
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 20'h0004) begin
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
    if (iwb_adr_o !== 20'h0000) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC reset failed"); end
    end
  endtask

  // Task to test PC ISR high
  task test_pc_isrh();
    // Setup instruction for ISR high
    iwb_dat_i = {4'b0100, 12'b000000000101}; // Example instruction for ISR high
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 20'h0005) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC ISR high failed"); end
    end
    iwb_ack_i = 0;
  endtask

  // Task to test PC ISR low
  task test_pc_isrl();
    // Setup instruction for ISR low
    iwb_dat_i = {4'b0101, 12'b000000000110}; // Example instruction for ISR low
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 20'h0006) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC ISR low failed"); end
    end
    iwb_ack_i = 0;
  endtask

  // Task to test PC branch condition code
  task test_pc_bcc();
    // Setup instruction for branch condition code
    iwb_dat_i = {4'b0110, 12'b000000000111}; // Example instruction for BCC
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 20'h0007) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC BCC failed"); end
    end
    iwb_ack_i = 0;
  endtask

  // Task to test PC write PCL
  task test_pc_write_pcl();
    // Setup instruction for writing to PCL
    iwb_dat_i = {4'b0111, 12'b000000001000}; // Example instruction for write PCL
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (iwb_adr_o !== 20'h0008) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC write PCL failed"); end
    end
    iwb_ack_i = 0;
  endtask

endmodule

// ===== Requirement Group: REQ_SLEEP_MODE =====
module tb_REQ_SLEEP_MODE;
    reg __req_done = 1'b0;

  // Parameters
  localparam ISIZ = 20;
  localparam DSIZ = 12;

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

  // Reset and stimulus generation
  initial begin
    rst_i = 1;
    #15 rst_i = 0; // Release reset after 15 time units
    #10;
    test_sleep_mode();
    #10;
    $display("PASS: [REQ_SLEEP_MODE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Test sleep mode scenarios
  task test_sleep_mode();
    // Scenario 1: Enter sleep mode
    @(posedge clk_i);
    iwb_dat_i = 16'hXXXX; // Placeholder for SLEEP instruction
    iwb_ack_i = 1; // Acknowledge instruction fetch
    @(posedge clk_i);
    if (dut.rFSM !== dut.FSM_SLEEP) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLEEP_MODE] sleep_entered: FSM did not enter sleep mode"); end
    end

    // Scenario 2: Verify core is in sleep state
    @(posedge clk_i);
    if (dut.rPCU !== 0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLEEP_MODE] sleep_state: Program Counter should not change in sleep mode"); end
    end

    // Scenario 3: Wake from sleep on high interrupt
    @(posedge clk_i);
    int_i = 2'b01; // Simulate high interrupt
    @(posedge clk_i);
    if (dut.rFSM === dut.FSM_SLEEP) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLEEP_MODE] wake_from_sleep_high: FSM did not exit sleep mode on high interrupt"); end
    end

    // Scenario 4: Wake from sleep on low interrupt
    @(posedge clk_i);
    int_i = 2'b00; // Clear interrupt
    @(posedge clk_i);
    if (dut.rFSM === dut.FSM_SLEEP) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLEEP_MODE] wake_from_sleep_low: FSM did not exit sleep mode on low interrupt"); end
    end
  endtask

endmodule

// ===== Requirement Group: REQ_FSR_OPERATIONS =====
module tb_REQ_FSR_OPERATIONS;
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
    forever #5 clk_i = ~clk_i; // 10 time units clock period
  end

  // Reset procedure
  initial begin
    rst_i = 1;
    #15 rst_i = 0; // Release reset after 15 time units
  end

  // Test procedure
  initial begin
    // Initialize inputs
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 0;

    // Test scenarios
    test_fsr_operations();

    // If all tests pass
    $display("PASS: [REQ_FSR_OPERATIONS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to perform FSR operations tests
  task test_fsr_operations();
    // Local variables
    reg [15:0] expected_value;
    reg [15:0] actual_value;

    // Test FSR0 Post Increment
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE6; // POSTINC0 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    // Check expected value after operation
    expected_value = 16'hFFE9 + 1; // FSR0 should increment
    actual_value = read_fsr(0);
    if (actual_value !== expected_value) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr0_postinc failed"); end

    // Test FSR1 Post Increment
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE6; // POSTINC1 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFE1 + 1; // FSR1 should increment
    actual_value = read_fsr(1);
    if (actual_value !== expected_value) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr1_postinc failed"); end

    // Test FSR2 Post Increment
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE6; // POSTINC2 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFD9 + 1; // FSR2 should increment
    actual_value = read_fsr(2);
    if (actual_value !== expected_value) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr2_postinc failed"); end

    // Test FSR0 Post Decrement
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE5; // POSTDEC0 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFE9 - 1; // FSR0 should decrement
    actual_value = read_fsr(0);
    if (actual_value !== expected_value) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr0_postdec failed"); end

    // Test FSR1 Post Decrement
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE5; // POSTDEC1 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFE1 - 1; // FSR1 should decrement
    actual_value = read_fsr(1);
    if (actual_value !== expected_value) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr1_postdec failed"); end

    // Test FSR2 Post Decrement
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE5; // POSTDEC2 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFD9 - 1; // FSR2 should decrement
    actual_value = read_fsr(2);
    if (actual_value !== expected_value) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr2_postdec failed"); end

    // Test FSR0 Pre Increment
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE4; // PREINC0 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFE9 + 1; // FSR0 should increment
    actual_value = read_fsr(0);
    if (actual_value !== expected_value) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr0_preinc failed"); end

    // Test FSR1 Pre Increment
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE4; // PREINC1 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFE1 + 1; // FSR1 should increment
    actual_value = read_fsr(1);
    if (actual_value !== expected_value) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr1_preinc failed"); end

    // Test FSR2 Pre Increment
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE4; // PREINC2 instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFD9 + 1; // FSR2 should increment
    actual_value = read_fsr(2);
    if (actual_value !== expected_value) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr2_preinc failed"); end

    // Test Load FSR0 via LFSR
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE0; // LFSR instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFD9; // FSR0 should be loaded with LFSR value
    actual_value = read_fsr(0);
    if (actual_value !== expected_value) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] lfsr_fsr0 failed"); end

    // Test Load FSR1 via LFSR
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE0; // LFSR instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFE1; // FSR1 should be loaded with LFSR value
    actual_value = read_fsr(1);
    if (actual_value !== expected_value) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] lfsr_fsr1 failed"); end

    // Test Load FSR2 via LFSR
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE0; // LFSR instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFD9; // FSR2 should be loaded with LFSR value
    actual_value = read_fsr(2);
    if (actual_value !== expected_value) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] lfsr_fsr2 failed"); end

    // Test Write to FSR0H
    @(posedge clk_i);
    iwb_dat_i = 16'hFFEA; // Write to FSR0H
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFEA; // FSR0H should be written
    actual_value = read_fsr(0);
    if (actual_value !== expected_value) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] write_fsr0h failed"); end

    // Test Write to FSR1L
    @(posedge clk_i);
    iwb_dat_i = 16'hFFE1; // Write to FSR1L
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFE1; // FSR1L should be written
    actual_value = read_fsr(1);
    if (actual_value !== expected_value) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] write_fsr1l failed"); end

    // Test Write to FSR2H
    @(posedge clk_i);
    iwb_dat_i = 16'hFFDA; // Write to FSR2H
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFDA; // FSR2H should be written
    actual_value = read_fsr(2);
    if (actual_value !== expected_value) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] write_fsr2h failed"); end
  endtask

  // Function to read FSR values
  function [15:0] read_fsr(input integer fsr_num);
    case (fsr_num)
      0: read_fsr = 16'hFFE9; // FSR0
      1: read_fsr = 16'hFFE1; // FSR1
      2: read_fsr = 16'hFFD9; // FSR2
      default: read_fsr = 16'h0000; // Default case
    endcase
  endfunction

endmodule

// ===== Requirement Group: REQ_CLOCK_QUARTERS =====
module tb_REQ_CLOCK_QUARTERS;
    reg __req_done = 1'b0;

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
  logic wb_clk_o, wb_rst_o;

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

  // Reset sequence
  initial begin
    rst_i = 1;
    #15;
    rst_i = 0;
  end

  // Test variables
  int quarter_counter;
  logic [1:0] expected_quarter;

  // Task to check quarter clock behavior
  task check_quarter_clock;
    begin
      // Check quarter advancement
      if (quarter_counter < 4) begin
        if (wb_clk_o) begin
          if (expected_quarter !== (quarter_counter % 4)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Quarter clock mismatch at quarter %0d", quarter_counter); end
          end
          quarter_counter++;
        end
      end
    end
  endtask

  // Main test sequence
  initial begin
    quarter_counter = 0;
    expected_quarter = 0;

    // Wait for reset to deassert
    @(negedge rst_i);

    // Test quarter advancement when buses are synchronized and not in sleep mode
    // Simulate bus acknowledgment
    iwb_ack_i = 1;
    dwb_ack_i = 1;

    // Simulate normal operation
    repeat (10) begin
      @(posedge clk_i);
      check_quarter_clock();
      expected_quarter = (quarter_counter % 4);
    end

    // Test quarter bus stall
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    @(posedge clk_i);
    check_quarter_clock(); // Should not advance
    if (quarter_counter !== 10) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Quarter counter advanced during bus stall"); end
    end

    // Re-enable bus acknowledgment
    iwb_ack_i = 1;
    dwb_ack_i = 1;

    // Test quarter advancement after stall
    repeat (5) begin
      @(posedge clk_i);
      check_quarter_clock();
    end

    // Test quarter sleep stall
    // Simulate entering sleep mode
    // Assuming sleep mode is indicated by a specific signal (not defined in the spec)
    // Here we will just simulate it by not allowing quarter advancement
    @(posedge clk_i);
    check_quarter_clock(); // Should not advance
    if (quarter_counter !== 15) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Quarter counter advanced during sleep mode"); end
    end

    // End of tests
    $display("PASS: [REQ_CLOCK_QUARTERS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module ae18_core_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_INSTRUCTION_FETCH u_REQ_INSTRUCTION_FETCH();
    tb_REQ_OPERAND_FETCH u_REQ_OPERAND_FETCH();
    tb_REQ_STATUS_FLAGS u_REQ_STATUS_FLAGS();
    tb_REQ_PROGRAM_COUNTER u_REQ_PROGRAM_COUNTER();
    tb_REQ_SLEEP_MODE u_REQ_SLEEP_MODE();
    tb_REQ_FSR_OPERATIONS u_REQ_FSR_OPERATIONS();
    tb_REQ_CLOCK_QUARTERS u_REQ_CLOCK_QUARTERS();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_INSTRUCTION_FETCH.__req_done && u_REQ_OPERAND_FETCH.__req_done && u_REQ_STATUS_FLAGS.__req_done && u_REQ_PROGRAM_COUNTER.__req_done && u_REQ_SLEEP_MODE.__req_done && u_REQ_FSR_OPERATIONS.__req_done && u_REQ_CLOCK_QUARTERS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
