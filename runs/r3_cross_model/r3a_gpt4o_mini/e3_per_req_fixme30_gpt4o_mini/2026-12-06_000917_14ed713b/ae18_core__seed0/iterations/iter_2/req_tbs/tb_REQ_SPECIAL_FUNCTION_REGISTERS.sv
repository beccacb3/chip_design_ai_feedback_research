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

  // Internal signals for driving DUT outputs
  logic [DSIZ-1:0] dwb_adr_int;
  logic [7:0] dwb_dat_int;
  logic dwb_stb_int;
  logic dwb_we_int;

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
    logic [7:0] expected_value;

    // Test read and write for each SFR
    write_and_read_sfr(16'hFFD1, 8'hAA); // WDTCON
    write_and_read_sfr(16'hFFD8, 8'hBB); // STATUS
    write_and_read_sfr(16'hFFD9, 8'hCC); // FSR2L
    write_and_read_sfr(16'hFFDA, 8'hDD); // FSR2H
    write_and_read_sfr(16'hFFE0, 8'hEE); // BSR
    write_and_read_sfr(16'hFFE1, 8'hFF); // FSR1L
    write_and_read_sfr(16'hFFE2, 8'h11); // FSR1H
    write_and_read_sfr(16'hFFE8, 8'h22); // WREG
    write_and_read_sfr(16'hFFE9, 8'h33); // FSR0L
    write_and_read_sfr(16'hFFEA, 8'h44); // FSR0H
    write_and_read_sfr(16'hFFF3, 8'h55); // PRODL
    write_and_read_sfr(16'hFFF4, 8'h66); // PRODH
    write_and_read_sfr(16'hFFD4, 8'h77); // PRNG
    write_and_read_sfr(16'hFFF5, 8'h88); // TABLAT
    write_and_read_sfr(16'hFFF6, 8'h99); // TBLPTRL
    write_and_read_sfr(16'hFFF7, 8'hAA); // TBLPTRH
    write_and_read_sfr(16'hFFF8, 8'hBB); // TBLPTRU
    write_and_read_sfr(16'hFFF9, 8'hCC); // PCL
    write_and_read_sfr(16'hFFFA, 8'hDD); // PCLATH
    write_and_read_sfr(16'hFFFB, 8'hEE); // PCLATU
    write_and_read_sfr(16'hFFFC, 8'hFF); // STKPTR
    write_and_read_sfr(16'hFFFD, 8'h11); // TOSL
    write_and_read_sfr(16'hFFFE, 8'h22); // TOSH
    write_and_read_sfr(16'hFFFF, 8'h33); // TOSU
  endtask

  // Task to write to SFR and read back to verify
  task write_and_read_sfr(input logic [15:0] addr, input logic [7:0] data);
    logic [7:0] expected;

    begin
      // Write to SFR
      expected = data;
      write_sfr(addr, data);
      // Read back from SFR
      read_sfr(addr, expected);
    end
  endtask

  // Task to write to SFR
  task write_sfr(input logic [15:0] addr, input logic [7:0] data);
    begin
      dwb_adr_int = addr[DSIZ-1:0];
      dwb_dat_int = data;
      dwb_we_int = 1;
      dwb_stb_int = 1;
      @(posedge clk_i);
      dwb_we_int = 0;
      dwb_stb_int = 0;
      @(posedge clk_i);
    end
  endtask

  // Task to read from SFR
  task read_sfr(input logic [15:0] addr, input logic [7:0] expected);
    begin
      dwb_adr_int = addr[DSIZ-1:0];
      dwb_stb_int = 1;
      @(posedge clk_i);
      // Wait for acknowledgment
      wait(dwb_ack_i);
      if (dwb_dat_i !== expected) begin
        $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] Read mismatch at address %h: expected %h, got %h", addr, expected, dwb_dat_i);
      end
      dwb_stb_int = 0;
      @(posedge clk_i);
    end
  endtask

  // Continuous assignments to drive DUT outputs
  always @* begin
    dwb_adr_o = dwb_adr_int;
    dwb_dat_o = dwb_dat_int;
    dwb_stb_o = dwb_stb_int;
    dwb_we_o = dwb_we_int;
  end

endmodule
