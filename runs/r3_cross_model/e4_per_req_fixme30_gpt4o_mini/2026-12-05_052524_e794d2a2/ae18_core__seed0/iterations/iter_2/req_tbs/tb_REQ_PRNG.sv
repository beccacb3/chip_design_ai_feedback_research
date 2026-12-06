module tb_REQ_PRNG;

  // Parameters
  localparam CLK_PERIOD = 10; // Clock period in time units

  // DUT signals
  logic wb_clk_o, wb_rst_o;
  logic [19:0] iwb_adr_o;
  logic [15:0] iwb_dat_o;
  logic iwb_stb_o, iwb_we_o;
  logic [1:0] iwb_sel_o;
  logic [15:0] iwb_dat_i;
  logic iwb_ack_i;
  logic [11:0] dwb_adr_o;
  logic [7:0] dwb_dat_o;
  logic dwb_stb_o, dwb_we_o;
  logic [7:0] dwb_dat_i;
  logic dwb_ack_i;
  logic [1:0] int_i;
  logic [7:6] inte_i;
  logic clk_i, rst_i;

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
    forever #(CLK_PERIOD / 2) clk_i = ~clk_i;
  end

  // Reset sequence
  initial begin
    rst_i = 1;
    #(CLK_PERIOD) rst_i = 0;
    #(CLK_PERIOD) rst_i = 1; // Release reset
  end

  // PRNG test scenarios
  initial begin
    // Wait for reset to settle
    @(posedge clk_i);
    
    // Test PRNG reset
    iwb_adr_o = 16'hFFD4; // PRNG address
    iwb_dat_o = 16'h0001; // Write value to reset PRNG
    iwb_stb_o = 1;
    iwb_we_o = 1;
    @(posedge clk_i);
    iwb_stb_o = 0;
    iwb_we_o = 0;

    // Wait for a clock cycle to ensure reset is processed
    @(posedge clk_i);

    // Check PRNG reset state
    iwb_adr_o = 16'hFFD4; // Read PRNG address
    iwb_stb_o = 1;
    @(posedge clk_i);
    iwb_stb_o = 0;

    // Wait for acknowledgment
    @(posedge iwb_ack_i);
    if (iwb_dat_i !== 16'h0000) begin
      $fatal(1, "FAIL: [REQ_PRNG] PRNG did not reset to zero state");
    end

    // Test PRNG operation
    // Allow PRNG to operate for a few cycles
    repeat (10) @(posedge clk_i);

    // Read PRNG value
    iwb_adr_o = 16'hFFD4; // Read PRNG address
    iwb_stb_o = 1;
    @(posedge clk_i);
    iwb_stb_o = 0;

    // Wait for acknowledgment
    @(posedge iwb_ack_i);
    logic [15:0] prng_value = iwb_dat_i;

    // Check if PRNG value is not zero after operation
    if (prng_value === 16'h0000) begin
      $fatal(1, "FAIL: [REQ_PRNG] PRNG value is zero during operation");
    end

    // Check if PRNG value changes over time
    logic [15:0] previous_value = prng_value;
    repeat (10) begin
      @(posedge clk_i);
      iwb_adr_o = 16'hFFD4; // Read PRNG address
      iwb_stb_o = 1;
      @(posedge clk_i);
      iwb_stb_o = 0;

      // Wait for acknowledgment
      @(posedge iwb_ack_i);
      prng_value = iwb_dat_i; // Update current PRNG value

      // Check if PRNG value has changed
      if (prng_value === previous_value) begin
        $fatal(1, "FAIL: [REQ_PRNG] PRNG value did not change");
      end
      previous_value = prng_value; // Update expected value
    end

    // If all checks pass
    $display("PASS: [REQ_PRNG]");
    $finish;
  end

endmodule
