module tb_REQ_STACK_OPERATIONS;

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
    $finish;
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

      // Wait for DUT to update state
      @(posedge clk_i);

      // Check TOS and STKPTR
      if (dut.iwb_dat_o != expected_tos) begin
        $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TOS mismatch on push");
      end
      if (dut.dwb_adr_o != expected_stkptr) begin
        $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] STKPTR mismatch on push");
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

      // Wait for DUT to update state
      @(posedge clk_i);

      // Check TOS and STKPTR
      if (dut.iwb_dat_o != expected_tos) begin
        $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TOS mismatch on pop");
      end
      if (dut.dwb_adr_o != expected_stkptr) begin
        $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] STKPTR mismatch on pop");
      end
    end

    // Test stack overflow
    @(posedge clk_i);
    expected_stkptr = STACK_SIZE - 1; // Set to max before overflow
    iwb_dat_i = MXSTK_PUSH; // Push to overflow
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;

    // Wait for DUT to update state
    @(posedge clk_i);

    // Check overflow flag (assuming it's an output)
    if (dut.dwb_dat_o != 1) begin
      $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Overflow flag not set");
    end

    // Test stack underflow
    @(posedge clk_i);
    expected_stkptr = 0; // Reset for underflow
    iwb_dat_i = MXSTK_POP; // Pop to underflow
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;

    // Wait for DUT to update state
    @(posedge clk_i);

    // Check underflow flag (assuming it's an output)
    if (dut.dwb_dat_o != 1) begin
      $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Underflow flag not set");
    end

    // Test writing directly to STKPTR
    @(posedge clk_i);
    expected_stkptr = 10;
    iwb_dat_i = expected_stkptr; // Write to STKPTR
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;

    // Wait for DUT to update state
    @(posedge clk_i);

    if (dut.dwb_adr_o != expected_stkptr) begin
      $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] STKPTR mismatch on direct write");
    end

    // Test writing directly to TOS
    @(posedge clk_i);
    expected_tos = 20;
    iwb_dat_i = expected_tos; // Write to TOS
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;

    // Wait for DUT to update state
    @(posedge clk_i);

    if (dut.iwb_dat_o != expected_tos) begin
      $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TOS mismatch on direct write");
    end
  endtask

endmodule
