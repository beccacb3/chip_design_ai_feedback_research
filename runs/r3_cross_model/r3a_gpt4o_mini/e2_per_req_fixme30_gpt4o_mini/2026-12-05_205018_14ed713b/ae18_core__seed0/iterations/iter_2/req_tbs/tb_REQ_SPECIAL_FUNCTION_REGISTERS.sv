module tb_REQ_SPECIAL_FUNCTION_REGISTERS;

  // Parameters for the DUT
  localparam ISIZ = 20;
  localparam DSIZ = 12;

  // DUT signals
  logic clk_i;
  logic rst_i;
  logic [ISIZ-1:0] iwb_adr_o;
  logic [15:0] iwb_dat_o;
  logic iwb_stb_o, iwb_we_o;
  logic [1:0] iwb_sel_o;
  logic [15:0] iwb_dat_i;
  logic iwb_ack_i;
  logic [DSIZ-1:0] dwb_adr_o;
  logic [7:0] dwb_dat_o;
  logic dwb_stb_o, dwb_we_o;
  logic [7:0] dwb_dat_i;
  logic dwb_ack_i;
  logic [1:0] int_i;
  logic [7:6] inte_i;
  logic wb_clk_o, wb_rst_o;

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
    #10 rst_i = 0; // Release reset after 10 time units
  end

  // Test procedure
  initial begin
    // Wait for reset to settle
    @(negedge rst_i);
    #10;

    // Run tests
    test_read_wdtcon();
    test_read_status();
    test_read_fsr2l();
    test_read_fsr2h();
    test_read_bsr();
    test_read_fsr1l();
    test_read_fsr1h();
    test_read_wreg();
    test_read_fsr0l();
    test_read_fsr0h();
    test_read_prodl();
    test_read_prodh();
    test_read_prng();
    test_read_tablat();
    test_read_tblptrl();
    test_read_tblptrh();
    test_read_tblptru();
    test_read_pcl();
    test_read_pclath();
    test_read_pclatu();
    test_read_stkptr();
    test_read_tosu();
    test_read_tosh();
    test_read_tosl();
    test_sfr_region_read();

    $display("PASS: [REQ_SPECIAL_FUNCTION_REGISTERS]");
    $finish;
  end

  // Task to read WDTCON
  task test_read_wdtcon();
    logic [15:0] expected_value = 16'hFFD1;
    logic [ISIZ-1:0] addr = 16'hFFD1; // Address for WDTCON
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10; // Wait for the DUT to process
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] WDTCON not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] WDTCON read value mismatch");
    end
    iwb_stb_o = 0; // Clear strobe
  endtask

  // Task to read STATUS
  task test_read_status();
    logic [15:0] expected_value = 16'hFFD8;
    logic [ISIZ-1:0] addr = 16'hFFD8; // Address for STATUS
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] STATUS not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] STATUS read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read FSR2L
  task test_read_fsr2l();
    logic [15:0] expected_value = 16'hFFD9;
    logic [ISIZ-1:0] addr = 16'hFFD9; // Address for FSR2L
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR2L not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR2L read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read FSR2H
  task test_read_fsr2h();
    logic [15:0] expected_value = 16'hFFDA;
    logic [ISIZ-1:0] addr = 16'hFFDA; // Address for FSR2H
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR2H not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR2H read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read BSR
  task test_read_bsr();
    logic [15:0] expected_value = 16'hFFE0;
    logic [ISIZ-1:0] addr = 16'hFFE0; // Address for BSR
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] BSR not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] BSR read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read FSR1L
  task test_read_fsr1l();
    logic [15:0] expected_value = 16'hFFE1;
    logic [ISIZ-1:0] addr = 16'hFFE1; // Address for FSR1L
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR1L not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR1L read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read FSR1H
  task test_read_fsr1h();
    logic [15:0] expected_value = 16'hFFE2;
    logic [ISIZ-1:0] addr = 16'hFFE2; // Address for FSR1H
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR1H not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR1H read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read WREG
  task test_read_wreg();
    logic [15:0] expected_value = 16'hFFE8;
    logic [ISIZ-1:0] addr = 16'hFFE8; // Address for WREG
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] WREG not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] WREG read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read FSR0L
  task test_read_fsr0l();
    logic [15:0] expected_value = 16'hFFE9;
    logic [ISIZ-1:0] addr = 16'hFFE9; // Address for FSR0L
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR0L not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR0L read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read FSR0H
  task test_read_fsr0h();
    logic [15:0] expected_value = 16'hFFEA;
    logic [ISIZ-1:0] addr = 16'hFFEA; // Address for FSR0H
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR0H not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR0H read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read PRODL
  task test_read_prodl();
    logic [15:0] expected_value = 16'hFFF3;
    logic [ISIZ-1:0] addr = 16'hFFF3; // Address for PRODL
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PRODL not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PRODL read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read PRODH
  task test_read_prodh();
    logic [15:0] expected_value = 16'hFFF4;
    logic [ISIZ-1:0] addr = 16'hFFF4; // Address for PRODH
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PRODH not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PRODH read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read PRNG
  task test_read_prng();
    logic [15:0] expected_value = 16'hFFD4;
    logic [ISIZ-1:0] addr = 16'hFFD4; // Address for PRNG
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PRNG not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PRNG read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read TABLAT
  task test_read_tablat();
    logic [15:0] expected_value = 16'hFFF5;
    logic [ISIZ-1:0] addr = 16'hFFF5; // Address for TABLAT
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TABLAT not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TABLAT read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read TBLPTRL
  task test_read_tblptrl();
    logic [15:0] expected_value = 16'hFFF6;
    logic [ISIZ-1:0] addr = 16'hFFF6; // Address for TBLPTRL
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TBLPTRL not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TBLPTRL read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read TBLPTRH
  task test_read_tblptrh();
    logic [15:0] expected_value = 16'hFFF7;
    logic [ISIZ-1:0] addr = 16'hFFF7; // Address for TBLPTRH
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TBLPTRH not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TBLPTRH read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read TBLPTRU
  task test_read_tblptru();
    logic [15:0] expected_value = 16'hFFF8;
    logic [ISIZ-1:0] addr = 16'hFFF8; // Address for TBLPTRU
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TBLPTRU not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TBLPTRU read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read PCL
  task test_read_pcl();
    logic [15:0] expected_value = 16'hFFF9;
    logic [ISIZ-1:0] addr = 16'hFFF9; // Address for PCL
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PCL not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PCL read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read PCLATH
  task test_read_pclath();
    logic [15:0] expected_value = 16'hFFFA;
    logic [ISIZ-1:0] addr = 16'hFFFA; // Address for PCLATH
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PCLATH not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PCLATH read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read PCLATU
  task test_read_pclatu();
    logic [15:0] expected_value = 16'hFFFB;
    logic [ISIZ-1:0] addr = 16'hFFFB; // Address for PCLATU
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PCLATU not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PCLATU read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read STKPTR
  task test_read_stkptr();
    logic [15:0] expected_value = 16'hFFFC;
    logic [ISIZ-1:0] addr = 16'hFFFC; // Address for STKPTR
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] STKPTR not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] STKPTR read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read TOSU
  task test_read_tosu();
    logic [15:0] expected_value = 16'hFFFF;
    logic [ISIZ-1:0] addr = 16'hFFFF; // Address for TOSU
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TOSU not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TOSU read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read TOSH
  task test_read_tosh();
    logic [15:0] expected_value = 16'hFFFE;
    logic [ISIZ-1:0] addr = 16'hFFFE; // Address for TOSH
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TOSH not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TOSH read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to read TOSL
  task test_read_tosl();
    logic [15:0] expected_value = 16'hFFFD;
    logic [ISIZ-1:0] addr = 16'hFFFD; // Address for TOSL
    iwb_stb_o = 1;
    iwb_we_o = 0;
    iwb_adr_o = addr;
    #10;
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TOSL not acknowledged");
    end
    if (iwb_dat_i !== expected_value) begin
      $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TOSL read value mismatch");
    end
    iwb_stb_o = 0;
  endtask

  // Task to test SFR region read
  task test_sfr_region_read();
    logic [15:0] expected_value = 16'hFFD8; // Example for STATUS
    for (int i = 0; i < 16'hFFFF; i++) begin
      iwb_adr_o = i; // Address for SFR region
      iwb_stb_o = 1;
      iwb_we_o = 0;
      #10;
      if (iwb_ack_i) begin
        if (iwb_dat_i !== expected_value) begin
          $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] SFR region read value mismatch at address %h", i);
        end
      end
      iwb_stb_o = 0;
    end
  endtask

endmodule
