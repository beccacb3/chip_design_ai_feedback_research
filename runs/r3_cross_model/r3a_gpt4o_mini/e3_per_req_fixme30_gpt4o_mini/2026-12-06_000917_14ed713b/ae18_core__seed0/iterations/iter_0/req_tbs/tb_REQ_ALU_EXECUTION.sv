module tb_REQ_ALU_EXECUTION;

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
    $finish;
  end

  // Task to test ALU operations
  task test_alu_operations();
    // Test cases
    alu_add(8'h01, 8'h02, 8'h03); // 1 + 2 = 3
    alu_addc(8'h01, 8'h02, 8'h04); // 1 + 2 + carry = 4
    alu_sub(8'h03, 8'h02, 8'h01); // 3 - 2 = 1
    alu_subc(8'h03, 8'h02, 8'h02); // 3 - 2 - carry = 0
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
      // Prepare inputs
      iwb_dat_i = {MXALU_ADD, a, b}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_add failed: expected %0h, got %0h", expected, dwb_dat_i);
      end
    end
  endtask

  task alu_addc(input logic [7:0] a, input logic [7:0] b, input logic [7:0] expected);
    begin
      // Prepare inputs
      iwb_dat_i = {MXALU_ADDC, a, b}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_addc failed: expected %0h, got %0h", expected, dwb_dat_i);
      end
    end
  endtask

  task alu_sub(input logic [7:0] a, input logic [7:0] b, input logic [7:0] expected);
    begin
      // Prepare inputs
      iwb_dat_i = {MXALU_SUB, a, b}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_sub failed: expected %0h, got %0h", expected, dwb_dat_i);
      end
    end
  endtask

  task alu_subc(input logic [7:0] a, input logic [7:0] b, input logic [7:0] expected);
    begin
      // Prepare inputs
      iwb_dat_i = {MXALU_SUBC, a, b}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_subc failed: expected %0h, got %0h", expected, dwb_dat_i);
      end
    end
  endtask

  task alu_neg(input logic [7:0] a, input logic [7:0] expected);
    begin
      // Prepare inputs
      iwb_dat_i = {MXALU_NEG, a}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_neg failed: expected %0h, got %0h", expected, dwb_dat_i);
      end
    end
  endtask

  task alu_rlc(input logic [7:0] a, input logic [7:0] expected);
    begin
      // Prepare inputs
      iwb_dat_i = {MXALU_RLC, a}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_rlc failed: expected %0h, got %0h", expected, dwb_dat_i);
      end
    end
  endtask

  task alu_rrc(input logic [7:0] a, input logic [7:0] expected);
    begin
      // Prepare inputs
      iwb_dat_i = {MXALU_RRC, a}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_rrc failed: expected %0h, got %0h", expected, dwb_dat_i);
      end
    end
  endtask

  task alu_rrnc(input logic [7:0] a, input logic [7:0] expected);
    begin
      // Prepare inputs
      iwb_dat_i = {MXALU_RRNC, a}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_rrnc failed: expected %0h, got %0h", expected, dwb_dat_i);
      end
    end
  endtask

  task alu_rlnc(input logic [7:0] a, input logic [7:0] expected);
    begin
      // Prepare inputs
      iwb_dat_i = {MXALU_RLNC, a}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_rlnc failed: expected %0h, got %0h", expected, dwb_dat_i);
      end
    end
  endtask

  task alu_swap(input logic [7:0] a, input logic [7:0] expected);
    begin
      // Prepare inputs
      iwb_dat_i = {MXALU_SWAP, a}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_swap failed: expected %0h, got %0h", expected, dwb_dat_i);
      end
    end
  endtask

  task alu_and(input logic [7:0] a, input logic [7:0] b, input logic [7:0] expected);
    begin
      // Prepare inputs
      iwb_dat_i = {MXALU_AND, a, b}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_and failed: expected %0h, got %0h", expected, dwb_dat_i);
      end
    end
  endtask

  task alu_ior(input logic [7:0] a, input logic [7:0] b, input logic [7:0] expected);
    begin
      // Prepare inputs
      iwb_dat_i = {MXALU_IOR, a, b}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_ior failed: expected %0h, got %0h", expected, dwb_dat_i);
      end
    end
  endtask

  task alu_xor(input logic [7:0] a, input logic [7:0] b, input logic [7:0] expected);
    begin
      // Prepare inputs
      iwb_dat_i = {MXALU_XOR, a, b}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== expected) begin
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_xor failed: expected %0h, got %0h", expected, dwb_dat_i);
      end
    end
  endtask

  task alu_add_zero_operands(input logic [7:0] a, input logic [7:0] b);
    begin
      // Prepare inputs
      iwb_dat_i = {MXALU_ADD, a, b}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== 8'h00) begin
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_add_zero_operands failed: expected 0, got %0h", dwb_dat_i);
      end
    end
  endtask

  task alu_add_maximum_operands(input logic [7:0] a, input logic [7:0] b);
    begin
      // Prepare inputs
      iwb_dat_i = {MXALU_ADD, a, b}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== 8'h00) begin // Assuming wrap around
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_add_maximum_operands failed: expected wrap around, got %0h", dwb_dat_i);
      end
    end
  endtask

  task alu_subtract_equal_operands(input logic [7:0] a, input logic [7:0] b);
    begin
      // Prepare inputs
      iwb_dat_i = {MXALU_SUB, a, b}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== 8'h00) begin
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_subtract_equal_operands failed: expected 0, got %0h", dwb_dat_i);
      end
    end
  endtask

  task alu_subtract_smaller_target(input logic [7:0] a, input logic [7:0] b);
    begin
      // Prepare inputs
      iwb_dat_i = {MXALU_SUB, a, b}; // Assuming instruction format
      iwb_ack_i = 1;
      #10; // Wait for operation to settle
      if (dwb_dat_i !== 8'hFF) begin // Assuming wrap around
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] alu_subtract_smaller_target failed: expected wrap around, got %0h", dwb_dat_i);
      end
    end
  endtask

endmodule
