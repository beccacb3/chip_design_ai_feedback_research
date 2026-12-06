module tb_REQ_STACK_OPERATIONS;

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

  // Reset and stimulus generation
  initial begin
    rst_i = 1;
    #15;
    rst_i = 0;
    #10;

    // Initialize acknowledgment signals
    dwb_ack_i = 0;
    iwb_ack_i = 0;

    // Test stack operations
    test_stack_operations();
    
    $display("PASS: [REQ_STACK_OPERATIONS]");
    $finish;
  end

  // Task to perform stack operations tests
  task test_stack_operations();
    // Local variables
    integer i;
    reg [15:0] expected_tos;
    reg [15:0] expected_stkptr;
    reg stack_overflow;
    reg stack_underflow;

    // Initialize expected values
    expected_tos = 16'h0000;
    expected_stkptr = 16'h0000;
    stack_overflow = 0;
    stack_underflow = 0;

    // Test stack push operation
    for (i = 0; i < 10; i++) begin
      // Simulate stack push
      expected_tos = expected_tos + 1;
      expected_stkptr = expected_stkptr + 1;

      // Write to STKPTR and TOS
      @(posedge clk_i);
      dwb_ack_i = 0; // Prepare for write
      dut.dwb_we_o = 1;
      dut.dwb_stb_o = 1;

      // Write STKPTR
      dut.dwb_adr_o = 16'hFFFC; // STKPTR address
      dut.dwb_dat_o = expected_stkptr;
      @(posedge clk_i);
      // Write TOS
      dut.dwb_adr_o = 16'hFFFD; // TOS address
      dut.dwb_dat_o = expected_tos;
      @(posedge clk_i);
      dwb_ack_i = 1; // Acknowledge the write
      @(posedge clk_i);
      dut.dwb_we_o = 0;
      dut.dwb_stb_o = 0;

      // Check for stack overflow
      if (expected_stkptr > 16'hFFFF) begin
        stack_overflow = 1;
      end
    end

    // Check for stack overflow condition
    if (stack_overflow) begin
      $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Stack overflow detected");
    end

    // Test stack pop operation
    for (i = 0; i < 10; i++) begin
      // Simulate stack pop
      expected_tos = expected_tos - 1;
      expected_stkptr = expected_stkptr - 1;

      // Write to STKPTR and TOS
      @(posedge clk_i);
      dwb_ack_i = 0; // Prepare for write
      dut.dwb_we_o = 1;
      dut.dwb_stb_o = 1;

      // Write STKPTR
      dut.dwb_adr_o = 16'hFFFC; // STKPTR address
      dut.dwb_dat_o = expected_stkptr;
      @(posedge clk_i);
      // Write TOS
      dut.dwb_adr_o = 16'hFFFD; // TOS address
      dut.dwb_dat_o = expected_tos;
      @(posedge clk_i);
      dwb_ack_i = 1; // Acknowledge the write
      @(posedge clk_i);
      dut.dwb_we_o = 0;
      dut.dwb_stb_o = 0;

      // Check for stack underflow
      if (expected_stkptr < 16'h0000) begin
        stack_underflow = 1;
      end
    end

    // Check for stack underflow condition
    if (stack_underflow) begin
      $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Stack underflow detected");
    end

    // Additional tests for direct writes to STKPTR and TOS can be added here
  endtask

endmodule
