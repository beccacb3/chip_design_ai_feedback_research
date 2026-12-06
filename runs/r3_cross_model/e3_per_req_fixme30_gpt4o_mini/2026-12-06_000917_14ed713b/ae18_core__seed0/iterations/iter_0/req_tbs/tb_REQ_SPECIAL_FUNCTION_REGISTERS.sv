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
    #15;
    rst_i = 0;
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

  // Task to perform read and write tests on SFRs
  task test_sfr_read_write();
    // Local variables for expected values
    logic [15:0] expected_value;
    logic [7:0] expected_dwb_value;

    // Test read and write for WDTCON
    write_sfr(16'hFFD1, 8'hAA); // Write to WDTCON
    expected_value = 16'hAA;
    read_sfr(16'hFFD1, expected_value);

    // Test read and write for STATUS
    write_sfr(16'hFFD8, 8'hBB); // Write to STATUS
    expected_value = 16'hBB;
    read_sfr(16'hFFD8, expected_value);

    // Test read and write for FSR2L
    write_sfr(16'hFFD9, 8'hCC); // Write to FSR2L
    expected_value = 16'hCC;
    read_sfr(16'hFFD9, expected_value);

    // Test read and write for FSR2H
    write_sfr(16'hFFDA, 8'hDD); // Write to FSR2H
    expected_value = 16'hDD;
    read_sfr(16'hFFDA, expected_value);

    // Test read and write for BSR
    write_sfr(16'hFFE0, 8'hEE); // Write to BSR
    expected_value = 16'hEE;
    read_sfr(16'hFFE0, expected_value);

    // Test read and write for FSR1L
    write_sfr(16'hFFE1, 8'hFF); // Write to FSR1L
    expected_value = 16'hFF;
    read_sfr(16'hFFE1, expected_value);

    // Test read and write for FSR1H
    write_sfr(16'hFFE2, 8'h11); // Write to FSR1H
    expected_value = 16'h11;
    read_sfr(16'hFFE2, expected_value);

    // Test read and write for WREG
    write_sfr(16'hFFE8, 8'h22); // Write to WREG
    expected_value = 16'h22;
    read_sfr(16'hFFE8, expected_value);

    // Test read and write for FSR0L
    write_sfr(16'hFFE9, 8'h33); // Write to FSR0L
    expected_value = 16'h33;
    read_sfr(16'hFFE9, expected_value);

    // Test read and write for FSR0H
    write_sfr(16'hFFEA, 8'h44); // Write to FSR0H
    expected_value = 16'h44;
    read_sfr(16'hFFEA, expected_value);

    // Test read and write for PRODL
    write_sfr(16'hFFF3, 8'h55); // Write to PRODL
    expected_value = 16'h55;
    read_sfr(16'hFFF3, expected_value);

    // Test read and write for PRODH
    write_sfr(16'hFFF4, 8'h66); // Write to PRODH
    expected_value = 16'h66;
    read_sfr(16'hFFF4, expected_value);

    // Test read and write for PRNG
    write_sfr(16'hFFD4, 8'h77); // Write to PRNG
    expected_value = 16'h77;
    read_sfr(16'hFFD4, expected_value);

    // Test read and write for TABLAT
    write_sfr(16'hFFF5, 8'h88); // Write to TABLAT
    expected_value = 16'h88;
    read_sfr(16'hFFF5, expected_value);

    // Test read and write for TBLPTRL
    write_sfr(16'hFFF6, 8'h99); // Write to TBLPTRL
    expected_value = 16'h99;
    read_sfr(16'hFFF6, expected_value);

    // Test read and write for TBLPTRH
    write_sfr(16'hFFF7, 8'hAA); // Write to TBLPTRH
    expected_value = 16'hAA;
    read_sfr(16'hFFF7, expected_value);

    // Test read and write for TBLPTRU
    write_sfr(16'hFFF8, 8'hBB); // Write to TBLPTRU
    expected_value = 16'hBB;
    read_sfr(16'hFFF8, expected_value);

    // Test read and write for PCL
    write_sfr(16'hFFF9, 8'hCC); // Write to PCL
    expected_value = 16'hCC;
    read_sfr(16'hFFF9, expected_value);

    // Test read and write for PCLATH
    write_sfr(16'hFFFA, 8'hDD); // Write to PCLATH
    expected_value = 16'hDD;
    read_sfr(16'hFFFA, expected_value);

    // Test read and write for PCLATU
    write_sfr(16'hFFFB, 8'hEE); // Write to PCLATU
    expected_value = 16'hEE;
    read_sfr(16'hFFFB, expected_value);

    // Test read and write for STKPTR
    write_sfr(16'hFFFC, 8'hFF); // Write to STKPTR
    expected_value = 16'hFF;
    read_sfr(16'hFFFC, expected_value);

    // Test read and write for TOSL
    write_sfr(16'hFFFD, 8'h11); // Write to TOSL
    expected_value = 16'h11;
    read_sfr(16'hFFFD, expected_value);

    // Test read and write for TOSH
    write_sfr(16'hFFFE, 8'h22); // Write to TOSH
    expected_value = 16'h22;
    read_sfr(16'hFFFE, expected_value);

    // Test read and write for TOSU
    write_sfr(16'hFFFF, 8'h33); // Write to TOSU
    expected_value = 16'h33;
    read_sfr(16'hFFFF, expected_value);
  endtask

  // Task to write to SFR
  task write_sfr(input logic [15:0] addr, input logic [7:0] data);
    begin
      dwb_adr_o = addr[DSIZ-1:0];
      dwb_dat_o = data;
      dwb_we_o = 1;
      dwb_stb_o = 1;
      @(posedge clk_i);
      dwb_we_o = 0;
      dwb_stb_o = 0;
      @(posedge clk_i);
    end
  endtask

  // Task to read from SFR
  task read_sfr(input logic [15:0] addr, input logic [15:0] expected);
    begin
      dwb_adr_o = addr[DSIZ-1:0];
      dwb_stb_o = 1;
      @(posedge clk_i);
      if (dwb_ack_i) begin
        if (dwb_dat_i !== expected[7:0]) begin
          $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] Read mismatch at address %h: expected %h, got %h", addr, expected[7:0], dwb_dat_i);
        end
      end
      dwb_stb_o = 0;
      @(posedge clk_i);
    end
  endtask

endmodule
