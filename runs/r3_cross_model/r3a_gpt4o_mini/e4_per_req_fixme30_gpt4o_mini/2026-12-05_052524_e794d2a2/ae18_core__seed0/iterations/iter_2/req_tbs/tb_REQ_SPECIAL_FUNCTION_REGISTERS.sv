module tb_REQ_SPECIAL_FUNCTION_REGISTERS;

  // Parameters for the DUT
  localparam ISIZ = 20;
  localparam DSIZ = 12;

  // SFR Addresses
  localparam aWDTCON = 16'hFFD1;
  localparam aSTATUS = 16'hFFD8;
  localparam aFSR2L = 16'hFFD9;
  localparam aFSR2H = 16'hFFDA;
  localparam aBSR = 16'hFFE0;
  localparam aFSR1L = 16'hFFE1;
  localparam aFSR1H = 16'hFFE2;
  localparam aWREG = 16'hFFE8;
  localparam aFSR0L = 16'hFFE9;
  localparam aFSR0H = 16'hFFEA;
  localparam aPRODL = 16'hFFF3;
  localparam aPRODH = 16'hFFF4;
  localparam aPRNG = 16'hFFD4;
  localparam aTABLAT = 16'hFFF5;
  localparam aTBLPTRL = 16'hFFF6;
  localparam aTBLPTRH = 16'hFFF7;
  localparam aTBLPTRU = 16'hFFF8;
  localparam aPCL = 16'hFFF9;
  localparam aPCLATH = 16'hFFFA;
  localparam aPCLATU = 16'hFFFB;
  localparam aSTKPTR = 16'hFFFC;
  localparam aTOSL = 16'hFFFD;
  localparam aTOSH = 16'hFFFE;
  localparam aTOSU = 16'hFFFF;

  // DUT signals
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
    forever #5 clk_i = ~clk_i; // 100MHz clock
  end

  // Reset procedure
  initial begin
    rst_i = 1;
    #10;
    rst_i = 0;
    #10;
  end

  // Test procedure
  initial begin
    // Initialize inputs
    iwb_dat_i = 16'h0000;
    dwb_dat_i = 8'h00;
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 2'b00;
    inte_i = 2'b00;

    // Wait for reset to complete
    @(negedge rst_i);

    // Test cases for special function registers
    test_sfr_read_write();

    // If all tests pass
    $display("PASS: [REQ_SPECIAL_FUNCTION_REGISTERS]");
    $finish;
  end

  // Task to perform read/write tests on SFRs
  task test_sfr_read_write();
    // Test read/write for each SFR
    perform_sfr_test(aWDTCON, 16'h1234);
    perform_sfr_test(aSTATUS, 16'h5678);
    perform_sfr_test(aFSR2L, 16'h9ABC);
    perform_sfr_test(aFSR2H, 16'hDEF0);
    perform_sfr_test(aBSR, 16'h1111);
    perform_sfr_test(aFSR1L, 16'h2222);
    perform_sfr_test(aFSR1H, 16'h3333);
    perform_sfr_test(aWREG, 16'h4444);
    perform_sfr_test(aFSR0L, 16'h5555);
    perform_sfr_test(aFSR0H, 16'h6666);
    perform_sfr_test(aPRODL, 16'h7777);
    perform_sfr_test(aPRODH, 16'h8888);
    perform_sfr_test(aPRNG, 16'h9999);
    perform_sfr_test(aTABLAT, 16'hAAAA);
    perform_sfr_test(aTBLPTRL, 16'hBBBB);
    perform_sfr_test(aTBLPTRH, 16'hCCCC);
    perform_sfr_test(aTBLPTRU, 16'hDDDD);
    perform_sfr_test(aPCL, 16'hEEEE);
    perform_sfr_test(aPCLATH, 16'hFFFF);
    perform_sfr_test(aPCLATU, 16'h0000);
    perform_sfr_test(aSTKPTR, 16'h1111);
    perform_sfr_test(aTOSL, 16'h2222);
    perform_sfr_test(aTOSH, 16'h3333);
    perform_sfr_test(aTOSU, 16'h4444);
  endtask

  // Task to perform individual SFR read/write tests
  task perform_sfr_test(input logic [15:0] addr, input logic [15:0] write_value);
    // Write to the SFR
    @(posedge clk_i);
    dwb_adr_o = addr[DSIZ-1:0];
    dwb_dat_o = write_value[7:0];
    dwb_we_o = 1;
    dwb_stb_o = 1;
    #10; // Wait for a clock cycle
    dwb_we_o = 0;
    dwb_stb_o = 0;

    // Wait for acknowledgment
    @(posedge clk_i);
    if (!dwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] Write to %h not acknowledged", addr);
    end

    // Read from the SFR
    @(posedge clk_i);
    dwb_adr_o = addr[DSIZ-1:0];
    dwb_stb_o = 1;
    #10; // Wait for a clock cycle
    dwb_stb_o = 0;

    // Wait for acknowledgment
    @(posedge clk_i);
    if (!dwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] Read from %h not acknowledged", addr);
    end

    // Check the read value
    if (dwb_dat_i !== write_value[7:0]) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] SFR read/write mismatch at address %h: expected %h, got %h", addr, write_value[7:0], dwb_dat_i);
    end
  endtask

endmodule
