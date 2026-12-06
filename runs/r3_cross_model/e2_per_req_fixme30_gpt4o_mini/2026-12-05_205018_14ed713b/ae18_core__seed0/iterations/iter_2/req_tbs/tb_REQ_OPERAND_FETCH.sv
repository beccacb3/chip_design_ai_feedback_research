module tb_REQ_OPERAND_FETCH;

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
    #10 perform_tests();
  end

  // Test procedure
  task perform_tests();
    // Initialize memory and signals
    initialize_memory();

    // Test cases
    check_operand_from_wreg(16'hFFE8, 8'hAA); // Example expected value
    check_operand_from_file(16'hFFE9, 8'hBB); // Example expected value
    check_operand_from_literal(16'h0001, 8'hCC); // Example expected value
    check_operand_from_mask(16'h0002, 8'hDD); // Example expected value
    check_target_from_file(16'hFFE1, 8'hEE); // Example expected value
    check_target_from_literal(16'h0003, 8'hFF); // Example expected value
    check_target_from_wreg(16'hFFE8, 8'hAA); // Example expected value
    check_effective_addr_bsr(16'hFFE0, 8'h11); // Example expected value
    check_effective_addr_bsa(16'hFFE0, 8'h22); // Example expected value
    check_effective_addr_lit(16'h0004, 8'h33); // Example expected value
    check_indirect_fsr0(16'hFFE9, 8'h44); // Example expected value
    check_indirect_fsr1(16'hFFEA, 8'h55); // Example expected value
    check_indirect_fsr2(16'hFFEB, 8'h66); // Example expected value
    check_preinc_fsr0(16'hFFEC, 8'h77); // Example expected value
    check_postinc_fsr1(16'hFFED, 8'h88); // Example expected value
    check_postdec_fsr2(16'hFFEE, 8'h99); // Example expected value

    $display("PASS: [REQ_OPERAND_FETCH]");
    $finish;
  endtask

  // Memory initialization
  task initialize_memory();
    iwb_dat_i = 16'h0000; // Example instruction
    dwb_dat_i = 8'h00;    // Example data
    iwb_ack_i = 0;
    dwb_ack_i = 0;
  endtask

  // Check functions for each scenario
  task check_operand_from_wreg(input logic [15:0] instruction, input logic [7:0] expected_value);
    iwb_dat_i = instruction; // Instruction to load WREG
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for the DUT to process
    if (dwb_dat_o !== expected_value) begin
      $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand from WREG mismatch");
    end
  endtask

  task check_operand_from_file(input logic [15:0] instruction, input logic [7:0] expected_value);
    iwb_dat_i = instruction; // Instruction to load from file register
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for the DUT to process
    if (dwb_dat_o !== expected_value) begin
      $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand from file register mismatch");
    end
  endtask

  task check_operand_from_literal(input logic [15:0] instruction, input logic [7:0] expected_value);
    iwb_dat_i = instruction; // Instruction to load literal
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for the DUT to process
    if (dwb_dat_o !== expected_value) begin
      $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand from literal mismatch");
    end
  endtask

  task check_operand_from_mask(input logic [15:0] instruction, input logic [7:0] expected_value);
    iwb_dat_i = instruction; // Instruction to load mask
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for the DUT to process
    if (dwb_dat_o !== expected_value) begin
      $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Operand from mask mismatch");
    end
  endtask

  task check_target_from_file(input logic [15:0] instruction, input logic [7:0] expected_value);
    iwb_dat_i = instruction; // Instruction to store to file register
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for the DUT to process
    if (dwb_dat_o !== expected_value) begin
      $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Target from file register mismatch");
    end
  endtask

  task check_target_from_literal(input logic [15:0] instruction, input logic [7:0] expected_value);
    iwb_dat_i = instruction; // Instruction to store literal
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for the DUT to process
    if (dwb_dat_o !== expected_value) begin
      $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Target from literal mismatch");
    end
  endtask

  task check_target_from_wreg(input logic [15:0] instruction, input logic [7:0] expected_value);
    iwb_dat_i = instruction; // Instruction to store from WREG
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for the DUT to process
    if (dwb_dat_o !== expected_value) begin
      $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Target from WREG mismatch");
    end
  endtask

  task check_effective_addr_bsr(input logic [15:0] instruction, input logic [7:0] expected_value);
    iwb_dat_i = instruction; // Instruction to use BSR
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for the DUT to process
    if (dwb_dat_o !== expected_value) begin
      $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Effective address BSR mismatch");
    end
  endtask

  task check_effective_addr_bsa(input logic [15:0] instruction, input logic [7:0] expected_value);
    iwb_dat_i = instruction; // Instruction to use BSA
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for the DUT to process
    if (dwb_dat_o !== expected_value) begin
      $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Effective address BSA mismatch");
    end
  endtask

  task check_effective_addr_lit(input logic [15:0] instruction, input logic [7:0] expected_value);
    iwb_dat_i = instruction; // Instruction to use literal
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for the DUT to process
    if (dwb_dat_o !== expected_value) begin
      $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Effective address literal mismatch");
    end
  endtask

  task check_indirect_fsr0(input logic [15:0] instruction, input logic [7:0] expected_value);
    iwb_dat_i = instruction; // Instruction for indirect FSR0
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for the DUT to process
    if (dwb_dat_o !== expected_value) begin
      $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Indirect addressing FSR0 mismatch");
    end
  endtask

  task check_indirect_fsr1(input logic [15:0] instruction, input logic [7:0] expected_value);
    iwb_dat_i = instruction; // Instruction for indirect FSR1
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for the DUT to process
    if (dwb_dat_o !== expected_value) begin
      $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Indirect addressing FSR1 mismatch");
    end
  endtask

  task check_indirect_fsr2(input logic [15:0] instruction, input logic [7:0] expected_value);
    iwb_dat_i = instruction; // Instruction for indirect FSR2
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for the DUT to process
    if (dwb_dat_o !== expected_value) begin
      $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Indirect addressing FSR2 mismatch");
    end
  endtask

  task check_preinc_fsr0(input logic [15:0] instruction, input logic [7:0] expected_value);
    iwb_dat_i = instruction; // Instruction for pre-increment FSR0
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for the DUT to process
    if (dwb_dat_o !== expected_value) begin
      $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Pre-increment FSR0 mismatch");
    end
  endtask

  task check_postinc_fsr1(input logic [15:0] instruction, input logic [7:0] expected_value);
    iwb_dat_i = instruction; // Instruction for post-increment FSR1
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for the DUT to process
    if (dwb_dat_o !== expected_value) begin
      $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Post-increment FSR1 mismatch");
    end
  endtask

  task check_postdec_fsr2(input logic [15:0] instruction, input logic [7:0] expected_value);
    iwb_dat_i = instruction; // Instruction for post-decrement FSR2
    iwb_ack_i = 1; // Acknowledge instruction fetch
    #10; // Wait for the DUT to process
    if (dwb_dat_o !== expected_value) begin
      $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Post-decrement FSR2 mismatch");
    end
  endtask

endmodule
