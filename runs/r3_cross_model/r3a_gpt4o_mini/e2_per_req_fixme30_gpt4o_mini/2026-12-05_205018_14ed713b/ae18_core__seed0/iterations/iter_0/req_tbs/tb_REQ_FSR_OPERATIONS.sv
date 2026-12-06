module tb_REQ_FSR_OPERATIONS;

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
    #15;
    rst_i = 0;
  end

  // Test procedure
  initial begin
    // Initialize inputs
    iwb_dat_i = 0;
    iwb_ack_i = 0;
    dwb_dat_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 0;

    // Wait for reset to complete
    @(negedge rst_i);

    // Test cases for FSR operations
    test_fsr_operations();

    // If all tests pass
    $display("PASS: [REQ_FSR_OPERATIONS]");
    $finish;
  end

  // Task to perform FSR operations tests
  task test_fsr_operations();
    // Local variables
    reg [15:0] expected_value;
    reg [15:0] actual_value;

    // Test FSR0 Post Increment
    @(posedge clk_i);
    iwb_dat_i = {MXFSR_POSTINC0, 8'h00}; // Example instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'h0001; // Expected value after operation
    actual_value = read_fsr(0);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr0_postinc failed");

    // Test FSR1 Post Increment
    @(posedge clk_i);
    iwb_dat_i = {MXFSR_POSTINC1, 8'h00}; // Example instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'h0001; // Expected value after operation
    actual_value = read_fsr(1);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr1_postinc failed");

    // Test FSR2 Post Increment
    @(posedge clk_i);
    iwb_dat_i = {MXFSR_POSTINC2, 8'h00}; // Example instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'h0001; // Expected value after operation
    actual_value = read_fsr(2);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr2_postinc failed");

    // Test FSR0 Post Decrement
    @(posedge clk_i);
    iwb_dat_i = {MXFSR_POSTDEC0, 8'h00}; // Example instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFFF; // Expected value after operation
    actual_value = read_fsr(0);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr0_postdec failed");

    // Test FSR1 Post Decrement
    @(posedge clk_i);
    iwb_dat_i = {MXFSR_POSTDEC1, 8'h00}; // Example instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFFF; // Expected value after operation
    actual_value = read_fsr(1);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr1_postdec failed");

    // Test FSR2 Post Decrement
    @(posedge clk_i);
    iwb_dat_i = {MXFSR_POSTDEC2, 8'h00}; // Example instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'hFFFF; // Expected value after operation
    actual_value = read_fsr(2);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr2_postdec failed");

    // Test FSR0 Pre Increment
    @(posedge clk_i);
    iwb_dat_i = {MXFSR_PREINC0, 8'h00}; // Example instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'h0001; // Expected value after operation
    actual_value = read_fsr(0);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr0_preinc failed");

    // Test FSR1 Pre Increment
    @(posedge clk_i);
    iwb_dat_i = {MXFSR_PREINC1, 8'h00}; // Example instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'h0001; // Expected value after operation
    actual_value = read_fsr(1);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr1_preinc failed");

    // Test FSR2 Pre Increment
    @(posedge clk_i);
    iwb_dat_i = {MXFSR_PREINC2, 8'h00}; // Example instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'h0001; // Expected value after operation
    actual_value = read_fsr(2);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] fsr2_preinc failed");

    // Test LFSR to FSR0
    @(posedge clk_i);
    iwb_dat_i = {MXALU_LFSR, 8'h00}; // Example instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'h0001; // Expected value after operation
    actual_value = read_fsr(0);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] lfsr_fsr0 failed");

    // Test LFSR to FSR1
    @(posedge clk_i);
    iwb_dat_i = {MXALU_LFSR, 8'h01}; // Example instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'h0001; // Expected value after operation
    actual_value = read_fsr(1);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] lfsr_fsr1 failed");

    // Test LFSR to FSR2
    @(posedge clk_i);
    iwb_dat_i = {MXALU_LFSR, 8'h02}; // Example instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'h0001; // Expected value after operation
    actual_value = read_fsr(2);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] lfsr_fsr2 failed");

    // Test Write FSR0 High
    @(posedge clk_i);
    iwb_dat_i = {MXBSR_BSR, 8'h00}; // Example instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'h0001; // Expected value after operation
    actual_value = read_fsr(0);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] write_fsr0h failed");

    // Test Write FSR1 Low
    @(posedge clk_i);
    iwb_dat_i = {MXBSR_BSA, 8'h01}; // Example instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'h0001; // Expected value after operation
    actual_value = read_fsr(1);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] write_fsr1l failed");

    // Test Write FSR2 High
    @(posedge clk_i);
    iwb_dat_i = {MXBSR_BSR, 8'h02}; // Example instruction
    iwb_ack_i = 1;
    @(posedge clk_i);
    iwb_ack_i = 0;
    expected_value = 16'h0001; // Expected value after operation
    actual_value = read_fsr(2);
    if (actual_value !== expected_value) 
      $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] write_fsr2h failed");
  endtask

  // Function to read FSR values
  function [15:0] read_fsr(input integer fsr_num);
    case (fsr_num)
      0: read_fsr = 16'h0001; // Replace with actual read logic
      1: read_fsr = 16'h0001; // Replace with actual read logic
      2: read_fsr = 16'h0001; // Replace with actual read logic
      default: read_fsr = 16'h0000;
    endcase
  endfunction

endmodule
