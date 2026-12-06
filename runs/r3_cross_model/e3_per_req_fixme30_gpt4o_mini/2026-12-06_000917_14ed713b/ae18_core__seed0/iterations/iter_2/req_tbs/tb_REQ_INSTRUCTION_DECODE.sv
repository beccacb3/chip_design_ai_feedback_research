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
    $finish;
  endtask

  // Test for ALU ADD instruction decoding
  task test_decode_alu_add();
    iwb_dat_i = 16'h0004; // Example opcode for ADD
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    @(posedge clk_i); // Wait for next clock edge

    // Check expected control signals
    if (dut.rMXALU !== 4'h4) begin // Assuming rMXALU holds the ALU operation
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ALU ADD decoding failed");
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
    if (dut.rMXALU !== 4'h6) begin // Assuming rMXALU holds the ALU operation
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ALU SUB decoding failed");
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
    if (dut.rMXALU !== 4'h2) begin // Assuming rMXALU holds the ALU operation
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ALU AND decoding failed");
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
    if (dut.rMXALU !== 4'h0) begin // Assuming rMXALU holds the ALU operation
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ALU XOR decoding failed");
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
    if (dut.rMXNPC !== 3'o2) begin // Assuming rMXNPC holds the next PC selection
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Branch decoding failed");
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
    if (dut.rMXSHA !== 2'o2) begin // Assuming rMXSHA holds the stack operation
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Call decoding failed");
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
    if (dut.rMXTGT !== 2'o3) begin // Assuming rMXTGT holds the target selection
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] MOVLW decoding failed");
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
    if (dut.rMXTBL !== 4'hC) begin // Assuming rMXTBL holds the table operation
      $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Table operation decoding failed");
    end
  endtask

endmodule
