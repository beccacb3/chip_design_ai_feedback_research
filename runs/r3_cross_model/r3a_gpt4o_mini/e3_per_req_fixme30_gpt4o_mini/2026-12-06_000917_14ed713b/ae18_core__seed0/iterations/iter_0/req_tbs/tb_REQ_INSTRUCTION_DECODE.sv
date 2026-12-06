module tb_REQ_INSTRUCTION_DECODE;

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
    run_tests();
  end

  // Test procedure
  task run_tests();
    // Test cases for instruction decoding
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
  endtask

  // Test for ALU ADD instruction decoding
  task test_decode_alu_add();
    // Setup instruction for ALU ADD
    iwb_dat_i = 16'h0004; // Example opcode for ADD
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;

    // Check expected control signals
    // Assuming rMXALU is the register for ALU operation
    // Check if the ALU operation is set to ADD
    if (dut.rMXALU !== MXALU_ADD) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ALU ADD decoding failed");
    end
  endtask

  // Test for ALU SUB instruction decoding
  task test_decode_alu_sub();
    // Setup instruction for ALU SUB
    iwb_dat_i = 16'h0006; // Example opcode for SUB
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;

    // Check expected control signals
    if (dut.rMXALU !== MXALU_SUB) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ALU SUB decoding failed");
    end
  endtask

  // Test for ALU AND instruction decoding
  task test_decode_alu_and();
    // Setup instruction for ALU AND
    iwb_dat_i = 16'h0002; // Example opcode for AND
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;

    // Check expected control signals
    if (dut.rMXALU !== MXALU_AND) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ALU AND decoding failed");
    end
  endtask

  // Test for ALU XOR instruction decoding
  task test_decode_alu_xor();
    // Setup instruction for ALU XOR
    iwb_dat_i = 16'h0000; // Example opcode for XOR
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;

    // Check expected control signals
    if (dut.rMXALU !== MXALU_XOR) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ALU XOR decoding failed");
    end
  endtask

  // Test for branch instruction decoding
  task test_decode_branch();
    // Setup instruction for branch
    iwb_dat_i = 16'h0008; // Example opcode for branch
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;

    // Check expected control signals
    // Assuming rMXNPC is the register for next PC selection
    if (dut.rMXNPC !== MXNPC_FAR) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Branch decoding failed");
    end
  endtask

  // Test for call instruction decoding
  task test_decode_call();
    // Setup instruction for call
    iwb_dat_i = 16'h000A; // Example opcode for call
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;

    // Check expected control signals
    if (dut.rMXSHA !== MXSHA_CALL) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Call decoding failed");
    end
  endtask

  // Test for MOVLW instruction decoding
  task test_decode_movlw();
    // Setup instruction for MOVLW
    iwb_dat_i = 16'h000C; // Example opcode for MOVLW
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;

    // Check expected control signals
    if (dut.rMXSRC !== MXSRC_LIT) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] MOVLW decoding failed");
    end
  endtask

  // Test for table operation instruction decoding
  task test_decode_table_op();
    // Setup instruction for table operation
    iwb_dat_i = 16'h000E; // Example opcode for table operation
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;

    // Check expected control signals
    if (dut.rMXTBL !== MXTBL_RD) begin
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Table operation decoding failed");
    end
  endtask

endmodule
