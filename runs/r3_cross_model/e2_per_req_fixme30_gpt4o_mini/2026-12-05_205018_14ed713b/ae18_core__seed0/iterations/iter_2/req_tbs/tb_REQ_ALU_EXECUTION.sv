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
    forever #5 clk_i = ~clk_i; // 100MHz clock
  end

  // Reset procedure
  initial begin
    rst_i = 1;
    #10;
    rst_i = 0;
    #10; // Wait for DUT to stabilize after reset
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
    $finish;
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

      // Wait for the output to stabilize
      #10;

      // Check result
      if (dwb_dat_i !== expected_result) begin
        $fatal(1, "FAIL: [REQ_ALU_EXECUTION] Expected %0h, got %0h for opcode %0h", expected_result, dwb_dat_i, opcode);
      end
    end
  endtask

endmodule
