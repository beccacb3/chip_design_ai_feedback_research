module tb_REQ_ALU_EXECUTION;

  // Parameters
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam WSIZ = 16;

  // ALU Operation Codes
  localparam MXALU_ADD = 4'h4;
  localparam MXALU_ADDC = 4'h5;
  localparam MXALU_SUB = 4'h6;
  localparam MXALU_SUBC = 4'h7;
  localparam MXALU_NEG = 4'hC;
  localparam MXALU_RRC = 4'hB;
  localparam MXALU_RLC = 4'h9;
  localparam MXALU_RRNC = 4'hA;
  localparam MXALU_RLNC = 4'h8;
  localparam MXALU_SWAP = 4'h3;
  localparam MXALU_AND = 4'h2;
  localparam MXALU_IOR = 4'h1;
  localparam MXALU_XOR = 4'h0;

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
    test_alu_add();
    test_alu_addc();
    test_alu_sub();
    test_alu_subc();
    test_alu_neg();
    test_alu_rrc();
    test_alu_rlc();
    test_alu_rrnc();
    test_alu_rlnc();
    test_alu_swap();
    test_alu_and();
    test_alu_ior();
    test_alu_xor();
    test_add_zero_operands();
    test_add_maximum_operands();
    test_subtract_equal_operands();
    test_subtract_smaller_target();
    $display("PASS: [REQ_ALU_EXECUTION]");
    $finish;
  endtask

  // ALU Test Tasks
  task test_alu_add();
    iwb_dat_i = {MXALU_ADD, 8'h01, 8'h02}; // ADD instruction with operands 1 and 2
    iwb_ack_i = 1;
    #10; // Wait for the operation to settle
    check_result(3, 0); // Expect result to be 3, carry flag should be 0
  endtask

  task test_alu_addc();
    iwb_dat_i = {MXALU_ADDC, 8'h01, 8'h02}; // ADDC instruction with operands 1 and 2
    iwb_ack_i = 1;
    #10;
    check_result(4, 0); // Expect result to be 4, carry flag should be 0
  endtask

  task test_alu_sub();
    iwb_dat_i = {MXALU_SUB, 8'h03, 8'h01}; // SUB instruction with operands 3 and 1
    iwb_ack_i = 1;
    #10;
    check_result(2, 0); // Expect result to be 2, carry flag should be 0
  endtask

  task test_alu_subc();
    iwb_dat_i = {MXALU_SUBC, 8'h03, 8'h01}; // SUBC instruction with operands 3 and 1
    iwb_ack_i = 1;
    #10;
    check_result(2, 0); // Expect result to be 2, carry flag should be 0
  endtask

  task test_alu_neg();
    iwb_dat_i = {MXALU_NEG, 8'h02}; // NEG instruction with operand 2
    iwb_ack_i = 1;
    #10;
    check_result(8'hFE, 0); // Expect result to be -2 (0xFE), carry flag should be 0
  endtask

  task test_alu_rrc();
    iwb_dat_i = {MXALU_RRC, 8'h04}; // RRC instruction with operand 4
    iwb_ack_i = 1;
    #10;
    check_result(8'h02, 0); // Expect result to be 2, carry flag should be 0
  endtask

  task test_alu_rlc();
    iwb_dat_i = {MXALU_RLC, 8'h04}; // RLC instruction with operand 4
    iwb_ack_i = 1;
    #10;
    check_result(8'h08, 0); // Expect result to be 8, carry flag should be 0
  endtask

  task test_alu_rrnc();
    iwb_dat_i = {MXALU_RRNC, 8'h04}; // RRNC instruction with operand 4
    iwb_ack_i = 1;
    #10;
    check_result(8'h02, 0); // Expect result to be 2, carry flag should be 0
  endtask

  task test_alu_rlnc();
    iwb_dat_i = {MXALU_RLNC, 8'h04}; // RLNC instruction with operand 4
    iwb_ack_i = 1;
    #10;
    check_result(8'h08, 0); // Expect result to be 8, carry flag should be 0
  endtask

  task test_alu_swap();
    iwb_dat_i = {MXALU_SWAP, 8'h12}; // SWAP instruction with operand 0x12
    iwb_ack_i = 1;
    #10;
    check_result(8'h21, 0); // Expect result to be 0x21, carry flag should be 0
  endtask

  task test_alu_and();
    iwb_dat_i = {MXALU_AND, 8'h0F, 8'hF0}; // AND instruction with operands 0x0F and 0xF0
    iwb_ack_i = 1;
    #10;
    check_result(8'h00, 0); // Expect result to be 0, carry flag should be 0
  endtask

  task test_alu_ior();
    iwb_dat_i = {MXALU_IOR, 8'h0F, 8'hF0}; // IOR instruction with operands 0x0F and 0xF0
    iwb_ack_i = 1;
    #10;
    check_result(8'hFF, 0); // Expect result to be 0xFF, carry flag should be 0
  endtask

  task test_alu_xor();
    iwb_dat_i = {MXALU_XOR, 8'h0F, 8'hF0}; // XOR instruction with operands 0x0F and 0xF0
    iwb_ack_i = 1;
    #10;
    check_result(8'hFF, 0); // Expect result to be 0xFF, carry flag should be 0
  endtask

  task test_add_zero_operands();
    iwb_dat_i = {MXALU_ADD, 8'h00, 8'h00}; // ADD instruction with zero operands
    iwb_ack_i = 1;
    #10;
    check_result(8'h00, 0); // Expect result to be 0, carry flag should be 0
  endtask

  task test_add_maximum_operands();
    iwb_dat_i = {MXALU_ADD, 8'hFF, 8'h01}; // ADD instruction with maximum operands
    iwb_ack_i = 1;
    #10;
    check_result(8'h00, 1); // Expect result to be 0, carry flag should be 1
  endtask

  task test_subtract_equal_operands();
    iwb_dat_i = {MXALU_SUB, 8'h05, 8'h05}; // SUB instruction with equal operands
    iwb_ack_i = 1;
    #10;
    check_result(8'h00, 0); // Expect result to be 0, carry flag should be 0
  endtask

  task test_subtract_smaller_target();
    iwb_dat_i = {MXALU_SUB, 8'h02, 8'h05}; // SUB instruction with smaller target
    iwb_ack_i = 1;
    #10;
    check_result(8'hFF, 1); // Expect result to be 0xFF, carry flag should be 1
  endtask

  // Check result task
  task check_result(input logic [7:0] expected_result, input logic expected_carry);
    logic actual_carry; // Assume carry flag is captured from a status register
    actual_carry = (dwb_dat_o[7] == 1'b1); // Example logic to determine carry flag

    // Check the result
    if (dwb_dat_o !== expected_result) begin
      $fatal(1, "FAIL: [REQ_ALU_EXECUTION] Expected result %0h, got %0h", expected_result, dwb_dat_o);
    end
    // Check the carry flag
    if (actual_carry !== expected_carry) begin
      $fatal(1, "FAIL: [REQ_ALU_EXECUTION] Expected carry %0b, got %0b", expected_carry, actual_carry);
    end
  endtask

endmodule
