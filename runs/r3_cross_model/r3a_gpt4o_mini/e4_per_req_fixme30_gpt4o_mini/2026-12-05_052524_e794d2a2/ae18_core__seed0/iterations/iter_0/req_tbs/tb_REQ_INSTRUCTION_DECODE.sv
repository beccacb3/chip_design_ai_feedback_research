module tb_REQ_INSTRUCTION_DECODE;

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
    // Initialize signals
    rst_i = 1;
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 0;

    // Reset DUT
    #10 rst_i = 0;
    #10 rst_i = 1;

    // Test cases
    test_decode_alu_add();
    test_decode_alu_sub();
    test_decode_alu_and();
    test_decode_alu_xor();
    test_decode_branch();
    test_decode_call();
    test_decode_movlw();
    test_decode_table_op();

    $display("PASS: [REQ_INSTRUCTION_DECODE]");
    $finish;
  end

  // Task to test ALU ADD decoding
  task test_decode_alu_add();
    // Prepare instruction for ALU ADD
    iwb_dat_i = 16'h0004; // Example opcode for ADD
    iwb_ack_i = 1;
    #10; // Wait for a clock cycle
    iwb_ack_i = 0;

    // Check expected control signals
    // Assuming rMXALU_ADD is the expected value for ALU ADD
    // Check the relevant rMX* registers here
    // Example: if (dut.rMXALU !== MXALU_ADD) ...
    // Replace with actual checks based on DUT implementation
    if (dut.rMXALU !== 4'h4) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ALU ADD decoding failed");
    end
  endtask

  // Task to test ALU SUB decoding
  task test_decode_alu_sub();
    iwb_dat_i = 16'h0006; // Example opcode for SUB
    iwb_ack_i = 1;
    #10;
    iwb_ack_i = 0;

    if (dut.rMXALU !== 4'h6) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ALU SUB decoding failed");
    end
  endtask

  // Task to test ALU AND decoding
  task test_decode_alu_and();
    iwb_dat_i = 16'h0002; // Example opcode for AND
    iwb_ack_i = 1;
    #10;
    iwb_ack_i = 0;

    if (dut.rMXALU !== 4'h2) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ALU AND decoding failed");
    end
  endtask

  // Task to test ALU XOR decoding
  task test_decode_alu_xor();
    iwb_dat_i = 16'h0000; // Example opcode for XOR
    iwb_ack_i = 1;
    #10;
    iwb_ack_i = 0;

    if (dut.rMXALU !== 4'h0) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ALU XOR decoding failed");
    end
  endtask

  // Task to test branch decoding
  task test_decode_branch();
    iwb_dat_i = 16'h0008; // Example opcode for branch
    iwb_ack_i = 1;
    #10;
    iwb_ack_i = 0;

    // Check expected branch control signals
    // Example: if (dut.rMXNPC !== MXNPC_BCC) ...
    if (dut.rMXNPC !== 3'h2) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Branch decoding failed");
    end
  endtask

  // Task to test call decoding
  task test_decode_call();
    iwb_dat_i = 16'h000A; // Example opcode for CALL
    iwb_ack_i = 1;
    #10;
    iwb_ack_i = 0;

    if (dut.rMXSHA !== 2'h2) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Call decoding failed");
    end
  endtask

  // Task to test MOVLW decoding
  task test_decode_movlw();
    iwb_dat_i = 16'h000C; // Example opcode for MOVLW
    iwb_ack_i = 1;
    #10;
    iwb_ack_i = 0;

    if (dut.rMXSRC !== 2'h3) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] MOVLW decoding failed");
    end
  endtask

  // Task to test table operation decoding
  task test_decode_table_op();
    iwb_dat_i = 16'h000E; // Example opcode for table operation
    iwb_ack_i = 1;
    #10;
    iwb_ack_i = 0;

    if (dut.rMXTBL !== 4'hC) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Table operation decoding failed");
    end
  endtask

endmodule
