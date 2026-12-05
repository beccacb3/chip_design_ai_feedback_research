module tb_REQ_SPECIAL_FUNCTION_REGISTERS;

  // Parameters for the DUT
  localparam ISIZ = 20;
  localparam DSIZ = 12;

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
    // Local variables for expected values
    logic [15:0] expected_value;
    logic [7:0] expected_dwb_value;

    // Test read/write for WDTCON
    expected_value = 16'hFFD1;
    perform_sfr_test(expected_value, 16'h1234, aWDTCON);

    // Test read/write for STATUS
    expected_value = 16'hFFD8;
    perform_sfr_test(expected_value, 16'h5678, aSTATUS);

    // Test read/write for FSR2L
    expected_value = 16'hFFD9;
    perform_sfr_test(expected_value, 16'h9ABC, aFSR2L);

    // Test read/write for FSR2H
    expected_value = 16'hFFDA;
    perform_sfr_test(expected_value, 16'hDEF0, aFSR2H);

    // Test read/write for BSR
    expected_value = 16'hFFE0;
    perform_sfr_test(expected_value, 16'h1111, aBSR);

    // Test read/write for FSR1L
    expected_value = 16'hFFE1;
    perform_sfr_test(expected_value, 16'h2222, aFSR1L);

    // Test read/write for FSR1H
    expected_value = 16'hFFE2;
    perform_sfr_test(expected_value, 16'h3333, aFSR1H);

    // Test read/write for WREG
    expected_value = 16'hFFE8;
    perform_sfr_test(expected_value, 16'h4444, aWREG);

    // Test read/write for FSR0L
    expected_value = 16'hFFE9;
    perform_sfr_test(expected_value, 16'h5555, aFSR0L);

    // Test read/write for FSR0H
    expected_value = 16'hFFEA;
    perform_sfr_test(expected_value, 16'h6666, aFSR0H);

    // Test read/write for PRODL
    expected_value = 16'hFFF3;
    perform_sfr_test(expected_value, 16'h7777, aPRODL);

    // Test read/write for PRODH
    expected_value = 16'hFFF4;
    perform_sfr_test(expected_value, 16'h8888, aPRODH);

    // Test read/write for PRNG
    expected_value = 16'hFFD4;
    perform_sfr_test(expected_value, 16'h9999, aPRNG);

    // Test read/write for TABLAT
    expected_value = 16'hFFF5;
    perform_sfr_test(expected_value, 16'hAAAA, aTABLAT);

    // Test read/write for TBLPTRL
    expected_value = 16'hFFF6;
    perform_sfr_test(expected_value, 16'hBBBB, aTBLPTRL);

    // Test read/write for TBLPTRH
    expected_value = 16'hFFF7;
    perform_sfr_test(expected_value, 16'hCCCC, aTBLPTRH);

    // Test read/write for TBLPTRU
    expected_value = 16'hFFF8;
    perform_sfr_test(expected_value, 16'hDDDD, aTBLPTRU);

    // Test read/write for PCL
    expected_value = 16'hFFF9;
    perform_sfr_test(expected_value, 16'hEEEE, aPCL);

    // Test read/write for PCLATH
    expected_value = 16'hFFFA;
    perform_sfr_test(expected_value, 16'hFFFF, aPCLATH);

    // Test read/write for PCLATU
    expected_value = 16'hFFFB;
    perform_sfr_test(expected_value, 16'h0000, aPCLATU);

    // Test read/write for STKPTR
    expected_value = 16'hFFFC;
    perform_sfr_test(expected_value, 16'h1111, aSTKPTR);

    // Test read/write for TOSL
    expected_value = 16'hFFFD;
    perform_sfr_test(expected_value, 16'h2222, aTOSL);

    // Test read/write for TOSH
    expected_value = 16'hFFFE;
    perform_sfr_test(expected_value, 16'h3333, aTOSH);

    // Test read/write for TOSU
    expected_value = 16'hFFFF;
    perform_sfr_test(expected_value, 16'h4444, aTOSU);
  endtask

  // Task to perform individual SFR read/write tests
  task perform_sfr_test(input logic [15:0] expected_addr, input logic [15:0] write_value, input logic [15:0] addr);
    // Write to the SFR
    @(posedge clk_i);
    dwb_adr_o = addr[DSIZ-1:0];
    dwb_dat_o = write_value[7:0];
    dwb_we_o = 1;
    dwb_stb_o = 1;
    #10; // Wait for a clock cycle
    dwb_we_o = 0;
    dwb_stb_o = 0;

    // Read from the SFR
    @(posedge clk_i);
    dwb_adr_o = expected_addr[DSIZ-1:0];
    dwb_stb_o = 1;
    #10; // Wait for a clock cycle
    dwb_stb_o = 0;

    // Check the read value
    if (dwb_dat_i !== write_value[7:0]) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] SFR read/write mismatch at address %h: expected %h, got %h", expected_addr, write_value[7:0], dwb_dat_i);
    end
  endtask

endmodule
