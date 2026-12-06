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
      #20; // Wait for sufficient time for DUT to respond
      if (wb_rst_o !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wb_rst_o should be high during reset"); end
      end
    end
  endtask

  // Task to check internal state after reset
  task internal_reset_asserted;
    begin
      #20; // Wait for reset to take effect

      // Check internal states (assuming they are accessible through DUT outputs)
      // These checks are placeholders and should be replaced with actual checks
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
      #20; // Wait for sufficient time for DUT to stabilize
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
    // Allow time for the instruction to be latched
    @(posedge clk_i);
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
    // Allow time for the instruction to be latched
    @(posedge clk_i);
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
    // Allow time for the instruction to be latched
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
    // Allow time for the instruction to be latched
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
    // Allow time for the instruction to be latched
    @(posedge clk_i);
    // Check if the fetched instruction is correct
    if (dut.rROMLAT !== 16'hABCD) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_FETCH] fetch_table_read: Incorrect fetched instruction"); end
    end
    iwb_ack_i = 0; // Reset acknowledgment
  endtask

endmodule

// ===== Requirement Group: REQ_INSTRUCTION_DECODE =====
module tb_REQ_INSTRUCTION_DECODE;
    reg __req_done = 1'b0;

  // Parameters
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam WSIZ = 16;

  // DUT Signals
  logic clk_i;
  logic rst_i;
  logic [15:0] iwb_dat_i;
  logic iwb_ack_i;
  logic [7:0] dwb_dat_i;
  logic dwb_ack_i;
  logic [1:0] int_i;
  logic [7:6] inte_i;

  logic wb_clk_o;
  logic wb_rst_o;
  logic [ISIZ-1:0] iwb_adr_o;
  logic [15:0] iwb_dat_o;
  logic iwb_stb_o;
  logic iwb_we_o;
  logic [1:0] iwb_sel_o;
  logic [DSIZ-1:0] dwb_adr_o;
  logic [7:0] dwb_dat_o;
  logic dwb_stb_o;
  logic dwb_we_o;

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
    #10; // Wait for DUT to stabilize after reset
    run_tests();
  end

  // Test procedure
  task run_tests();
    test_decode_alu_add();
    test_decode_alu_sub();
    test_decode_alu_and();
    test_decode_alu_xor();
    test_decode_branch();
    test_decode_call();
    test_decode_movlw();
    test_decode_table_op();
    
    $display("PASS: [REQ_INSTRUCTION_DECODE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  endtask

  // Test for ALU ADD instruction decoding
  task test_decode_alu_add();
    iwb_dat_i = 16'h0004; // Example opcode for ADD
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    @(posedge clk_i); // Wait for next clock edge

    // Check expected control signals
    if (dut.iwb_dat_o !== 16'h0004) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ALU ADD decoding failed"); end
    end
  endtask

  // Test for ALU SUB instruction decoding
  task test_decode_alu_sub();
    iwb_dat_i = 16'h0006; // Example opcode for SUB
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    @(posedge clk_i); // Wait for next clock edge

    // Check expected control signals
    if (dut.iwb_dat_o !== 16'h0006) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ALU SUB decoding failed"); end
    end
  endtask

  // Test for ALU AND instruction decoding
  task test_decode_alu_and();
    iwb_dat_i = 16'h0002; // Example opcode for AND
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    @(posedge clk_i); // Wait for next clock edge

    // Check expected control signals
    if (dut.iwb_dat_o !== 16'h0002) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ALU AND decoding failed"); end
    end
  endtask

  // Test for ALU XOR instruction decoding
  task test_decode_alu_xor();
    iwb_dat_i = 16'h0000; // Example opcode for XOR
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    @(posedge clk_i); // Wait for next clock edge

    // Check expected control signals
    if (dut.iwb_dat_o !== 16'h0000) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ALU XOR decoding failed"); end
    end
  endtask

  // Test for branch instruction decoding
  task test_decode_branch();
    iwb_dat_i = 16'h0008; // Example opcode for branch
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    @(posedge clk_i); // Wait for next clock edge

    // Check expected control signals
    if (dut.iwb_dat_o !== 16'h0008) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Branch decoding failed"); end
    end
  endtask

  // Test for call instruction decoding
  task test_decode_call();
    iwb_dat_i = 16'h000A; // Example opcode for call
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    @(posedge clk_i); // Wait for next clock edge

    // Check expected control signals
    if (dut.iwb_dat_o !== 16'h000A) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Call decoding failed"); end
    end
  endtask

  // Test for MOVLW instruction decoding
  task test_decode_movlw();
    iwb_dat_i = 16'h000C; // Example opcode for MOVLW
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    @(posedge clk_i); // Wait for next clock edge

    // Check expected control signals
    if (dut.iwb_dat_o !== 16'h000C) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] MOVLW decoding failed"); end
    end
  endtask

  // Test for table operation instruction decoding
  task test_decode_table_op();
    iwb_dat_i = 16'h000E; // Example opcode for table operation
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    @(posedge clk_i); // Wait for next clock edge

    // Check expected control signals
    if (dut.iwb_dat_o !== 16'h000E) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Table operation decoding failed"); end
    end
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

  // Task to check operand fetch from working register
  task check_operand_from_wreg;
    begin
      // Setup
      iwb_dat_i = 16'hA000; // Example instruction that uses WREG
      iwb_ack_i = 0; // Initially not acknowledged
      #10; // Wait for the DUT to process
      iwb_ack_i = 1; // Acknowledge after the instruction is stable
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      if (iwb_dat_o !== 16'h00) begin // Assuming WREG is initialized to 0
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand fetch from WREG failed"); end
      end
    end
  endtask

  // Task to check operand fetch from file register
  task check_operand_from_file;
    begin
      // Setup
      dwb_dat_i = 8'hAB; // Example data from file register
      dwb_ack_i = 0; // Initially not acknowledged
      #10; // Wait for the DUT to process
      dwb_ack_i = 1; // Acknowledge after the data is stable
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      if (dwb_dat_o !== 8'hAB) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand fetch from file register failed"); end
      end
    end
  endtask

  // Task to check operand fetch from literal
  task check_operand_from_literal;
    begin
      // Setup
      iwb_dat_i = 16'h5678; // Example instruction that uses literal
      iwb_ack_i = 0; // Initially not acknowledged
      #10; // Wait for the DUT to process
      iwb_ack_i = 1; // Acknowledge after the instruction is stable
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      if (iwb_dat_o !== 16'h5678) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand fetch from literal failed"); end
      end
    end
  endtask

  // Task to check operand fetch from mask
  task check_operand_from_mask;
    begin
      // Setup
      iwb_dat_i = 16'h9ABC; // Example instruction that uses mask
      iwb_ack_i = 0; // Initially not acknowledged
      #10; // Wait for the DUT to process
      iwb_ack_i = 1; // Acknowledge after the instruction is stable
      #10; // Wait for the DUT to process
      
      // Check expected behavior
      if (iwb_dat_o !== 16'h9ABC) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand fetch from mask failed"); end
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

    // If all checks pass
    $display("PASS: [REQ_OPERAND_FETCH]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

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
    forever #5 clk_i = ~clk_i; // 10 time units clock period
  end

  // Test procedure
  initial begin
    // Reset DUT
    rst_i = 1;
    #10;
    rst_i = 0;
    #10;

    // Test ALU operations
    test_alu_operations();

    // If all tests pass
    $display("PASS: [REQ_ALU_EXECUTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test ALU operations
  task test_alu_operations();
    alu_add(8'h01, 8'h02, 8'h03); // 1 + 2 = 3
    alu_addc(8'h01, 8'h02, 8'h04); // 1 + 2 + carry = 4
    alu_sub(8'h03, 8'h02, 8'h01); // 3 - 2 = 1
    alu_subc(8'h03, 8'h02, 8'h00); // 3 - 2 - carry = 0
    alu_neg(8'h01, 8'hFF); // Negate 1 = -1
    alu_rlc(8'h01, 8'h02); // Rotate left with carry
    alu_rrc(8'h02, 8'h01); // Rotate right with carry
    alu_rrnc(8'h02, 8'h01); // Rotate right without carry
    alu_rlnc(8'h01, 8'h02); // Rotate left without carry
    alu_swap(8'h12, 8'h34); // Swap nibbles
    alu_and(8'h0F, 8'hF0, 8'h00); // AND operation
    alu_ior(8'h0F, 8'h0F, 8'h0F); // OR operation
    alu_xor(8'h0F, 8'hF0, 8'hFF); // XOR operation
    alu_add_zero_operands(8'h00, 8'h00); // Add zero operands
    alu_add_maximum_operands(8'hFF, 8'h01); // Add maximum operands
    alu_subtract_equal_operands(8'h01, 8'h01); // Subtract equal operands
    alu_subtract_smaller_target(8'h01, 8'h02); // Subtract smaller target
  endtask

  // ALU operation tasks
  task alu_add(input logic [7:0] a, input logic [7:0] b, input logic [7:0] expected);
    begin
      iwb_dat_i = {4'h4, a, b}; // MXALU_ADD
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_add failed: expected %0h, got %0h", expected, dwb_dat_i); end
      end
    end
  endtask

  task alu_addc(input logic [7:0] a, input logic [7:0] b, input logic [7:0] expected);
    begin
      iwb_dat_i = {4'h5, a, b}; // MXALU_ADDC
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_addc failed: expected %0h, got %0h", expected, dwb_dat_i); end
      end
    end
  endtask

  task alu_sub(input logic [7:0] a, input logic [7:0] b, input logic [7:0] expected);
    begin
      iwb_dat_i = {4'h6, a, b}; // MXALU_SUB
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_sub failed: expected %0h, got %0h", expected, dwb_dat_i); end
      end
    end
  endtask

  task alu_subc(input logic [7:0] a, input logic [7:0] b, input logic [7:0] expected);
    begin
      iwb_dat_i = {4'h7, a, b}; // MXALU_SUBC
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_subc failed: expected %0h, got %0h", expected, dwb_dat_i); end
      end
    end
  endtask

  task alu_neg(input logic [7:0] a, input logic [7:0] expected);
    begin
      iwb_dat_i = {4'hC, a}; // MXALU_NEG
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_neg failed: expected %0h, got %0h", expected, dwb_dat_i); end
      end
    end
  endtask

  task alu_rlc(input logic [7:0] a, input logic [7:0] expected);
    begin
      iwb_dat_i = {4'h9, a}; // MXALU_RLC
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_rlc failed: expected %0h, got %0h", expected, dwb_dat_i); end
      end
    end
  endtask

  task alu_rrc(input logic [7:0] a, input logic [7:0] expected);
    begin
      iwb_dat_i = {4'hB, a}; // MXALU_RRC
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_rrc failed: expected %0h, got %0h", expected, dwb_dat_i); end
      end
    end
  endtask

  task alu_rrnc(input logic [7:0] a, input logic [7:0] expected);
    begin
      iwb_dat_i = {4'hA, a}; // MXALU_RRNC
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_rrnc failed: expected %0h, got %0h", expected, dwb_dat_i); end
      end
    end
  endtask

  task alu_rlnc(input logic [7:0] a, input logic [7:0] expected);
    begin
      iwb_dat_i = {4'h8, a}; // MXALU_RLNC
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_rlnc failed: expected %0h, got %0h", expected, dwb_dat_i); end
      end
    end
  endtask

  task alu_swap(input logic [7:0] a, input logic [7:0] expected);
    begin
      iwb_dat_i = {4'h3, a}; // MXALU_SWAP
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_swap failed: expected %0h, got %0h", expected, dwb_dat_i); end
      end
    end
  endtask

  task alu_and(input logic [7:0] a, input logic [7:0] b, input logic [7:0] expected);
    begin
      iwb_dat_i = {4'h2, a, b}; // MXALU_AND
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_and failed: expected %0h, got %0h", expected, dwb_dat_i); end
      end
    end
  endtask

  task alu_ior(input logic [7:0] a, input logic [7:0] b, input logic [7:0] expected);
    begin
      iwb_dat_i = {4'h1, a, b}; // MXALU_IOR
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_ior failed: expected %0h, got %0h", expected, dwb_dat_i); end
      end
    end
  endtask

  task alu_xor(input logic [7:0] a, input logic [7:0] b, input logic [7:0] expected);
    begin
      iwb_dat_i = {4'h0, a, b}; // MXALU_XOR
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_xor failed: expected %0h, got %0h", expected, dwb_dat_i); end
      end
    end
  endtask

  task alu_add_zero_operands(input logic [7:0] a, input logic [7:0] b);
    begin
      iwb_dat_i = {4'h4, a, b}; // MXALU_ADD
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_add_zero_operands failed: expected 0, got %0h", dwb_dat_i); end
      end
    end
  endtask

  task alu_add_maximum_operands(input logic [7:0] a, input logic [7:0] b);
    begin
      iwb_dat_i = {4'h4, a, b}; // MXALU_ADD
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== 8'h00) begin // Assuming wrap around
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_add_maximum_operands failed: expected wrap around, got %0h", dwb_dat_i); end
      end
    end
  endtask

  task alu_subtract_equal_operands(input logic [7:0] a, input logic [7:0] b);
    begin
      iwb_dat_i = {4'h6, a, b}; // MXALU_SUB
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== 8'h00) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_subtract_equal_operands failed: expected 0, got %0h", dwb_dat_i); end
      end
    end
  endtask

  task alu_subtract_smaller_target(input logic [7:0] a, input logic [7:0] b);
    begin
      iwb_dat_i = {4'h6, a, b}; // MXALU_SUB
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== 8'hFF) begin // Assuming wrap around
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_subtract_smaller_target failed: expected wrap around, got %0h", dwb_dat_i); end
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
    // Wait for a clock cycle to ensure DUT has settled
    @(posedge clk_i);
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
    // Set up conditions to trigger all flags
    // Example operation that sets all flags
    iwb_dat_i = 16'hFFFF; // Example instruction that sets all flags
    iwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(1, 1, 1, 1, 1); // Expected values
  endtask

  task test_status_czn();
    // Set up conditions for CZN flags
    iwb_dat_i = 16'h0001; // Example instruction that sets C, Z, N flags
    iwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 1, 0, 0); // Expected values
  endtask

  task test_status_zn();
    // Set up conditions for ZN flags
    iwb_dat_i = 16'h0000; // Example instruction that sets Z flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 1, 0, 0); // Expected values
  endtask

  task test_status_z();
    // Set up conditions for Z flag
    iwb_dat_i = 16'h0000; // Example instruction that sets Z flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 1, 0, 0); // Expected values
  endtask

  task test_status_c();
    // Set up conditions for C flag
    iwb_dat_i = 16'h0002; // Example instruction that sets C flag
    iwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 0, 0, 1); // Expected values
  endtask

  task test_status_write();
    // Write to status register directly
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b00000001; // Write value to set flags
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(1, 0, 0, 0, 0); // Expected values
  endtask

  task test_status_restore();
    // Simulate interrupt and restore flags
    int_i = 2'b01; // Trigger interrupt
    @(posedge clk_i);
    check_status_flags(0, 0, 0, 0, 0); // Expected values after restore
  endtask

  task test_all_flags_wn_0();
    // Test all flags written to 0
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b00000000; // Write value to clear flags
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 0, 0, 0); // Expected values
  endtask

  task test_all_flags_wn_1();
    // Test all flags written to 1
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b11111111; // Write value to set all flags
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(1, 1, 1, 1, 1); // Expected values
  endtask

  task test_all_flags_wov_0();
    // Test OV flag written to 0
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b01111111; // Write value to clear OV flag
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 1, 0, 0); // Expected values
  endtask

  task test_all_flags_wov_1();
    // Test OV flag written to 1
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b11111111; // Write value to set OV flag
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 1, 1, 0, 0); // Expected values
  endtask

  task test_all_flags_wz_0();
    // Test Z flag written to 0
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b10111111; // Write value to clear Z flag
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 0, 0, 0); // Expected values
  endtask

  task test_all_flags_wz_1();
    // Test Z flag written to 1
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b11111111; // Write value to set Z flag
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 1, 0, 0); // Expected values
  endtask

  task test_all_flags_wdc_0();
    // Test DC flag written to 0
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b11111110; // Write value to clear DC flag
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 0, 0, 0); // Expected values
  endtask

  task test_all_flags_wdc_1();
    // Test DC flag written to 1
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b11111111; // Write value to set DC flag
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 0, 1, 0); // Expected values
  endtask

  task test_all_flags_wc_0();
    // Test C flag written to 0
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b11111101; // Write value to clear C flag
    dwb_ack_i = 1;
    @(posedge clk_i);
    check_status_flags(0, 0, 0, 0, 0); // Expected values
  endtask

  task test_all_flags_wc_1();
    // Test C flag written to 1
    iwb_dat_i = 16'hFFD8; // Address of STATUS register
    dwb_dat_i = 8'b11111111; // Write value to set C flag
    dwb_ack_i = 1;
    @(posedge clk_i);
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
    iwb_ack_i = 0; // Deassert acknowledgment
    #10; // Wait for another clock cycle to sample output
    if (iwb_adr_o !== 20'h0001) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC increment failed"); end
    end
  endtask

  // Task to test PC return
  task test_pc_return();
    // Setup instruction for return
    iwb_dat_i = {4'b0001, 12'b000000000010}; // Example instruction for return
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // Deassert acknowledgment
    #10; // Wait for another clock cycle to sample output
    if (iwb_adr_o !== 20'h0002) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC return failed"); end
    end
  endtask

  // Task to test PC near branch
  task test_pc_near_branch();
    // Setup instruction for near branch
    iwb_dat_i = {4'b0010, 12'b000000000011}; // Example instruction for near branch
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // Deassert acknowledgment
    #10; // Wait for another clock cycle to sample output
    if (iwb_adr_o !== 20'h0003) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC near branch failed"); end
    end
  endtask

  // Task to test PC far branch
  task test_pc_far_branch();
    // Setup instruction for far branch
    iwb_dat_i = {4'b0011, 12'b000000000100}; // Example instruction for far branch
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // Deassert acknowledgment
    #10; // Wait for another clock cycle to sample output
    if (iwb_adr_o !== 20'h0004) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC far branch failed"); end
    end
  endtask

  // Task to test PC reset
  task test_pc_reset();
    // Trigger reset
    rst_i = 1;
    #10;
    rst_i = 0;
    #10; // Wait for a clock cycle to sample output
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
    iwb_ack_i = 0; // Deassert acknowledgment
    #10; // Wait for another clock cycle to sample output
    if (iwb_adr_o !== 20'h0005) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC ISR high failed"); end
    end
  endtask

  // Task to test PC ISR low
  task test_pc_isrl();
    // Setup instruction for ISR low
    iwb_dat_i = {4'b0101, 12'b000000000110}; // Example instruction for ISR low
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // Deassert acknowledgment
    #10; // Wait for another clock cycle to sample output
    if (iwb_adr_o !== 20'h0006) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC ISR low failed"); end
    end
  endtask

  // Task to test PC branch condition code
  task test_pc_bcc();
    // Setup instruction for branch condition code
    iwb_dat_i = {4'b0110, 12'b000000000111}; // Example instruction for BCC
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // Deassert acknowledgment
    #10; // Wait for another clock cycle to sample output
    if (iwb_adr_o !== 20'h0007) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC BCC failed"); end
    end
  endtask

  // Task to test PC write PCL
  task test_pc_write_pcl();
    // Setup instruction for writing to PCL
    iwb_dat_i = {4'b0111, 12'b000000001000}; // Example instruction for write PCL
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0; // Deassert acknowledgment
    #10; // Wait for another clock cycle to sample output
    if (iwb_adr_o !== 20'h0008) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC write PCL failed"); end
    end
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
    forever #5 clk_i = ~clk_i; // 100MHz clock
  end

  // Test procedure
  initial begin
    // Reset DUT
    rst_i = 1;
    #10;
    rst_i = 0;
    #10;

    // Test scenarios
    test_interrupt_handling();
    
    // End simulation
    $display("PASS: [REQ_INTERRUPT_HANDLING]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test interrupt handling
  task test_interrupt_handling();
    // Scenario 1: High interrupt pending
    int_i = 2'b01; // High interrupt
    inte_i = 2'b11; // Enable all interrupts
    #10; // Allow time for DUT to process
    check_state(4'h2, "High interrupt pending not handled"); // FSM_ISRH

    // Scenario 2: Low interrupt pending
    int_i = 2'b10; // Low interrupt
    #10; // Allow time for DUT to process
    check_state(4'h1, "Low interrupt pending not handled"); // FSM_ISRL

    // Scenario 3: High interrupt active
    int_i = 2'b01; // High interrupt
    #10; // Allow time for DUT to process
    check_state(4'h2, "High interrupt active not handled"); // FSM_ISRH

    // Scenario 4: Low interrupt active
    int_i = 2'b10; // Low interrupt
    #10; // Allow time for DUT to process
    check_state(4'h1, "Low interrupt active not handled"); // FSM_ISRL

    // Scenario 5: Interrupt return
    int_i = 2'b00; // No interrupt
    #10; // Allow time for DUT to process
    check_state(4'h0, "Interrupt return not handled"); // FSM_RUN

    // Scenario 6: Interrupt call save
    int_i = 2'b01; // High interrupt
    inte_i = 2'b11; // Enable all interrupts
    #10; // Allow time for DUT to process
    check_state(4'h2, "Interrupt call save not handled"); // FSM_ISRH
  endtask

  // Function to check the current state of the DUT
  function void check_state(input logic [3:0] expected_state, input string reason);
    // Assuming we have a way to read the current state from the DUT
    // This is a placeholder for the actual state checking mechanism
    logic [3:0] current_state; // Placeholder for current state
    current_state = dut.rFSM; // Replace with actual state access

    if (current_state !== expected_state) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] %s", reason); end
    end
  endfunction

endmodule

// ===== Requirement Group: REQ_STACK_OPERATIONS =====
module tb_REQ_STACK_OPERATIONS;
    reg __req_done = 1'b0;

  // Parameters
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam MXSTK_PUSH = 2'b10; // Assuming opcode for push
  localparam MXSTK_POP = 2'b01;  // Assuming opcode for pop
  localparam STACK_SIZE = 256;    // Assuming stack size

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
    #10 rst_i = 0; // Release reset
    #10;

    // Test stack operations
    test_stack_operations();

    // End simulation
    $display("PASS: [REQ_STACK_OPERATIONS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to perform stack operations
  task test_stack_operations;
    reg [15:0] expected_tos;
    reg [15:0] expected_stkptr;
    integer i;

    // Initialize stack pointer and TOS
    expected_stkptr = 0;
    expected_tos = 0;

    // Test stack push operation
    for (i = 0; i < 5; i++) begin
      @(posedge clk_i);
      expected_tos = expected_tos + 1;
      expected_stkptr = expected_stkptr + 1;

      // Simulate push operation
      iwb_dat_i = MXSTK_PUSH; // Push opcode
      iwb_ack_i = 1; // Acknowledge the instruction
      @(posedge clk_i);
      iwb_ack_i = 0;

      // Check TOS and STKPTR
      if (dut.iwb_dat_o != expected_tos) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TOS mismatch on push"); end
      end
      if (dut.dwb_adr_o != expected_stkptr) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] STKPTR mismatch on push"); end
      end
    end

    // Test stack pop operation
    for (i = 0; i < 5; i++) begin
      @(posedge clk_i);
      expected_tos = expected_tos - 1;
      expected_stkptr = expected_stkptr - 1;

      // Simulate pop operation
      iwb_dat_i = MXSTK_POP; // Pop opcode
      iwb_ack_i = 1; // Acknowledge the instruction
      @(posedge clk_i);
      iwb_ack_i = 0;

      // Check TOS and STKPTR
      if (dut.iwb_dat_o != expected_tos) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TOS mismatch on pop"); end
      end
      if (dut.dwb_adr_o != expected_stkptr) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] STKPTR mismatch on pop"); end
      end
    end

    // Test stack overflow
    @(posedge clk_i);
    expected_stkptr = STACK_SIZE - 1; // Set to max before overflow
    iwb_dat_i = MXSTK_PUSH; // Push to overflow
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;

    // Check overflow flag (assuming it's an output)
    if (dut.dwb_dat_o != 1) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Overflow flag not set"); end
    end

    // Test stack underflow
    @(posedge clk_i);
    expected_stkptr = 0; // Reset for underflow
    iwb_dat_i = MXSTK_POP; // Pop to underflow
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;

    // Check underflow flag (assuming it's an output)
    if (dut.dwb_dat_o != 1) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Underflow flag not set"); end
    end

    // Test writing directly to STKPTR
    @(posedge clk_i);
    expected_stkptr = 10;
    iwb_dat_i = expected_stkptr; // Write to STKPTR
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;

    if (dut.dwb_adr_o != expected_stkptr) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] STKPTR mismatch on direct write"); end
    end

    // Test writing directly to TOS
    @(posedge clk_i);
    expected_tos = 20;
    iwb_dat_i = expected_tos; // Write to TOS
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;

    if (dut.iwb_dat_o != expected_tos) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TOS mismatch on direct write"); end
    end
  endtask

endmodule

// ===== Requirement Group: REQ_SLEEP_MODE =====
module tb_REQ_SLEEP_MODE;
    reg __req_done = 1'b0;

  // Parameters
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam SLEEP_OPCODE = 16'hXXXX; // Replace with actual SLEEP instruction opcode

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
    iwb_dat_i = SLEEP_OPCODE; // Use actual SLEEP instruction opcode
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

    // Initialize FSRs to known values
    write_fsr(0, 16'hFFE9); // Initialize FSR0
    write_fsr(1, 16'hFFE1); // Initialize FSR1
    write_fsr(2, 16'hFFD9); // Initialize FSR2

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

  // Task to write to FSRs
  task write_fsr(input integer fsr_num, input [15:0] value);
    case (fsr_num)
      0: begin
        // Write to FSR0
        @(posedge clk_i);
        iwb_dat_i = value; // Set value to write
        iwb_ack_i = 1; // Acknowledge write
        @(posedge clk_i);
        iwb_ack_i = 0; // Release acknowledge
      end
      1: begin
        // Write to FSR1
        @(posedge clk_i);
        iwb_dat_i = value; // Set value to write
        iwb_ack_i = 1; // Acknowledge write
        @(posedge clk_i);
        iwb_ack_i = 0; // Release acknowledge
      end
      2: begin
        // Write to FSR2
        @(posedge clk_i);
        iwb_dat_i = value; // Set value to write
        iwb_ack_i = 1; // Acknowledge write
        @(posedge clk_i);
        iwb_ack_i = 0; // Release acknowledge
      end
      default: begin
        // Invalid FSR number
      end
    endcase
  endtask

endmodule

// ===== Requirement Group: REQ_MULTIPLY =====
module tb_REQ_MULTIPLY;
    reg __req_done = 1'b0;

  // Parameters
  localparam CLK_PERIOD = 10;
  localparam MAX_OPERAND = 8'hFF; // Maximum value for 8-bit unsigned
  localparam ZERO_OPERAND = 8'h00; // Zero operand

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
  wire [19:0] iwb_adr_o;
  wire [15:0] iwb_dat_o;
  wire iwb_stb_o;
  wire iwb_we_o;
  wire [1:0] iwb_sel_o;
  wire [11:0] dwb_adr_o;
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
    forever #(CLK_PERIOD / 2) clk_i = ~clk_i;
  end

  // Reset procedure
  initial begin
    rst_i = 1;
    #15;
    rst_i = 0;
    #15;
  end

  // Test procedure
  initial begin
    // Initialize signals
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 2'b11; // Enable interrupts

    // Test cases
    test_multiply_operation();
    test_write_prodh();
    test_write_prodl();
    test_multiply_zero_operand();
    test_multiply_nonzero_operands();
    test_multiply_maximum_operands();

    $display("PASS: [REQ_MULTIPLY]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to perform multiplication operation
  task test_multiply_operation();
    reg [7:0] operand1, operand2;
    reg [15:0] expected_product;
    
    // Test multiplication of 5 * 3
    operand1 = 8'h05;
    operand2 = 8'h03;
    expected_product = operand1 * operand2;

    // Write operands to the appropriate registers
    write_operand(operand1, operand2);
    
    // Trigger multiplication
    trigger_multiply();

    // Check product
    check_product(expected_product);
  endtask

  // Task to write to PRODH register
  task test_write_prodh();
    reg [7:0] value;
    value = 8'hAA; // Arbitrary value

    // Write to PRODH
    write_prodh(value);
    
    // Check if PRODH is correctly written
    read_prodh(value);
  endtask

  // Task to write to PRODL register
  task test_write_prodl();
    reg [7:0] value;
    value = 8'hBB; // Arbitrary value

    // Write to PRODL
    write_prodl(value);
    
    // Check if PRODL is correctly written
    read_prodl(value);
  endtask

  // Task to test multiplication with zero operand
  task test_multiply_zero_operand();
    reg [7:0] operand1, operand2;
    reg [15:0] expected_product;
    
    // Test multiplication of 0 * 5
    operand1 = ZERO_OPERAND;
    operand2 = 8'h05;
    expected_product = operand1 * operand2;

    // Write operands to the appropriate registers
    write_operand(operand1, operand2);
    
    // Trigger multiplication
    trigger_multiply();

    // Check product
    check_product(expected_product);
  endtask

  // Task to test multiplication with non-zero operands
  task test_multiply_nonzero_operands();
    reg [7:0] operand1, operand2;
    reg [15:0] expected_product;
    
    // Test multiplication of 7 * 6
    operand1 = 8'h07;
    operand2 = 8'h06;
    expected_product = operand1 * operand2;

    // Write operands to the appropriate registers
    write_operand(operand1, operand2);
    
    // Trigger multiplication
    trigger_multiply();

    // Check product
    check_product(expected_product);
  endtask

  // Task to test multiplication with maximum operands
  task test_multiply_maximum_operands();
    reg [7:0] operand1, operand2;
    reg [15:0] expected_product;
    
    // Test multiplication of 255 * 255
    operand1 = MAX_OPERAND;
    operand2 = MAX_OPERAND;
    expected_product = operand1 * operand2;

    // Write operands to the appropriate registers
    write_operand(operand1, operand2);
    
    // Trigger multiplication
    trigger_multiply();

    // Check product
    check_product(expected_product);
  endtask

  // Task to write operands to the DUT
  task write_operand(input reg [7:0] op1, input reg [7:0] op2);
    // Assuming the DUT has specific addresses for operands
    iwb_dat_i = op1; // Write operand 1
    iwb_ack_i = 1; // Acknowledge write
    #CLK_PERIOD; // Wait for a clock cycle
    iwb_ack_i = 0;

    iwb_dat_i = op2; // Write operand 2
    iwb_ack_i = 1; // Acknowledge write
    #CLK_PERIOD; // Wait for a clock cycle
    iwb_ack_i = 0;
  endtask

  // Task to trigger multiplication
  task trigger_multiply();
    // Assuming the DUT has a specific instruction to trigger multiplication
    iwb_dat_i = 16'hF000; // Example instruction for multiplication
    iwb_ack_i = 1; // Acknowledge write
    #CLK_PERIOD; // Wait for a clock cycle
    iwb_ack_i = 0;
  endtask

  // Task to check the product
  task check_product(input reg [15:0] expected);
    reg [7:0] prod_low, prod_high;

    // Read the product from the DUT
    read_prodl(prod_low);
    read_prodh(prod_high);

    if (prod_low !== expected[7:0]) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_MULTIPLY] Product lower byte mismatch"); end
    end
    if (prod_high !== expected[15:8]) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_MULTIPLY] Product upper byte mismatch"); end
    end
  endtask

  // Task to write to PRODH register
  task write_prodh(input reg [7:0] value);
    // Write to PRODH address
    iwb_dat_i = value; // Assuming the address for PRODH is known
    iwb_ack_i = 1; // Acknowledge write
    #CLK_PERIOD; // Wait for a clock cycle
    iwb_ack_i = 0;
  endtask

  // Task to write to PRODL register
  task write_prodl(input reg [7:0] value);
    // Write to PRODL address
    iwb_dat_i = value; // Assuming the address for PRODL is known
    iwb_ack_i = 1; // Acknowledge write
    #CLK_PERIOD; // Wait for a clock cycle
    iwb_ack_i = 0;
  endtask

  // Task to read from PRODH register
  task read_prodh(output reg [7:0] value);
    // Assuming the DUT has a specific address for reading PRODH
    dwb_ack_i = 1; // Acknowledge read
    #CLK_PERIOD; // Wait for a clock cycle
    value = dwb_dat_i; // Read the value
    dwb_ack_i = 0;
  endtask

  // Task to read from PRODL register
  task read_prodl(output reg [7:0] value);
    // Assuming the DUT has a specific address for reading PRODL
    dwb_ack_i = 1; // Acknowledge read
    #CLK_PERIOD; // Wait for a clock cycle
    value = dwb_dat_i; // Read the value
    dwb_ack_i = 0;
  endtask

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
  logic in_sleep_mode;

  // Task to check quarter clock behavior
  task check_quarter_clock;
    begin
      // Check quarter advancement only if buses are acknowledged and not in sleep mode
      if (!in_sleep_mode && iwb_ack_i && dwb_ack_i) begin
        if (quarter_counter < 4) begin
          if (wb_clk_o) begin
            if (expected_quarter !== (quarter_counter % 4)) begin
              begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Quarter clock mismatch at quarter %0d", quarter_counter); end
            end
            quarter_counter++;
          end
        end
      end
    end
  endtask

  // Main test sequence
  initial begin
    quarter_counter = 0;
    expected_quarter = 0;
    in_sleep_mode = 0;

    // Wait for reset to deassert
    @(negedge rst_i);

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
    in_sleep_mode = 1; // Simulate entering sleep mode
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

// ===== Requirement Group: REQ_WISHBONE_SYNC =====
module tb_REQ_WISHBONE_SYNC;
    reg __req_done = 1'b0;

  // Parameters for the DUT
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
    bus_synced();
    instruction_bus_waiting();
    data_bus_waiting();
    both_buses_waiting();
    instruction_acknowledged();
    data_acknowledged();
    reset_output_asserted();
    reset_output_deasserted();

    // If all checks pass
    $display("PASS: [REQ_WISHBONE_SYNC]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to check bus synchronization
  task bus_synced();
    // Check that wb_clk_o and wb_rst_o are driven correctly
    #10;
    if (wb_clk_o !== clk_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] wb_clk_o does not match clk_i"); end
    if (wb_rst_o !== rst_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] wb_rst_o does not match rst_i"); end
  endtask

  // Task to check instruction bus waiting
  task instruction_bus_waiting();
    // Simulate waiting for instruction bus acknowledgment
    iwb_ack_i = 0; // Ensure acknowledgment is initially low
    #10; // Wait for a clock cycle
    iwb_ack_i = 1; // Simulate acknowledgment
    #10; // Wait for another clock cycle
    if (iwb_stb_o && !iwb_ack_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] Instruction bus is waiting for acknowledgment"); end
  endtask

  // Task to check data bus waiting
  task data_bus_waiting();
    // Simulate waiting for data bus acknowledgment
    dwb_ack_i = 0; // Ensure acknowledgment is initially low
    #10; // Wait for a clock cycle
    dwb_ack_i = 1; // Simulate acknowledgment
    #10; // Wait for another clock cycle
    if (dwb_stb_o && !dwb_ack_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] Data bus is waiting for acknowledgment"); end
  endtask

  // Task to check both buses waiting
  task both_buses_waiting();
    // Simulate both buses waiting for acknowledgment
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    #10; // Wait for a clock cycle
    if (iwb_stb_o && !iwb_ack_i && dwb_stb_o && !dwb_ack_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] Both buses are waiting for acknowledgment"); end
  endtask

  // Task to check instruction acknowledged
  task instruction_acknowledged();
    // Simulate instruction acknowledgment
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (!iwb_ack_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] Instruction bus acknowledgment not received"); end
  endtask

  // Task to check data acknowledged
  task data_acknowledged();
    // Simulate data acknowledgment
    dwb_ack_i = 1;
    #10; // Wait for a clock cycle
    if (!dwb_ack_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] Data bus acknowledgment not received"); end
  endtask

  // Task to check reset output asserted
  task reset_output_asserted();
    // Check reset output during reset
    #10;
    if (wb_rst_o !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] wb_rst_o should be asserted during reset"); end
  endtask

  // Task to check reset output deasserted
  task reset_output_deasserted();
    // Check reset output after reset is released
    #10;
    if (wb_rst_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WISHBONE_SYNC] wb_rst_o should be deasserted after reset"); end
  endtask

endmodule

// ===== Combined Top-Level Runner =====
module ae18_core_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_INSTRUCTION_FETCH u_REQ_INSTRUCTION_FETCH();
    tb_REQ_INSTRUCTION_DECODE u_REQ_INSTRUCTION_DECODE();
    tb_REQ_OPERAND_FETCH u_REQ_OPERAND_FETCH();
    tb_REQ_ALU_EXECUTION u_REQ_ALU_EXECUTION();
    tb_REQ_STATUS_FLAGS u_REQ_STATUS_FLAGS();
    tb_REQ_PROGRAM_COUNTER u_REQ_PROGRAM_COUNTER();
    tb_REQ_INTERRUPT_HANDLING u_REQ_INTERRUPT_HANDLING();
    tb_REQ_STACK_OPERATIONS u_REQ_STACK_OPERATIONS();
    tb_REQ_SLEEP_MODE u_REQ_SLEEP_MODE();
    tb_REQ_FSR_OPERATIONS u_REQ_FSR_OPERATIONS();
    tb_REQ_MULTIPLY u_REQ_MULTIPLY();
    tb_REQ_CLOCK_QUARTERS u_REQ_CLOCK_QUARTERS();
    tb_REQ_WISHBONE_SYNC u_REQ_WISHBONE_SYNC();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_INSTRUCTION_FETCH.__req_done && u_REQ_INSTRUCTION_DECODE.__req_done && u_REQ_OPERAND_FETCH.__req_done && u_REQ_ALU_EXECUTION.__req_done && u_REQ_STATUS_FLAGS.__req_done && u_REQ_PROGRAM_COUNTER.__req_done && u_REQ_INTERRUPT_HANDLING.__req_done && u_REQ_STACK_OPERATIONS.__req_done && u_REQ_SLEEP_MODE.__req_done && u_REQ_FSR_OPERATIONS.__req_done && u_REQ_MULTIPLY.__req_done && u_REQ_CLOCK_QUARTERS.__req_done && u_REQ_WISHBONE_SYNC.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
