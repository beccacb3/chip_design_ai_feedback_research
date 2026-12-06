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

  // Reset procedure
  initial begin
    rst_i = 1;
    #(CLK_PERIOD) rst_i = 0; // Release reset after one clock cycle
  end

  // Task to write to instruction memory
  task write_iwb(input logic [19:0] addr, input logic [15:0] data);
    begin
      iwb_adr_o = addr;
      iwb_dat_o = data;
      iwb_stb_o = 1;
      iwb_we_o = 1;
      @(posedge clk_i);
      iwb_stb_o = 0;
      iwb_we_o = 0;
      @(posedge clk_i); // Wait for next clock cycle
    end
  endtask

  // Task to read from instruction memory
  task read_iwb(input logic [19:0] addr);
    begin
      iwb_adr_o = addr;
      iwb_stb_o = 1;
      @(posedge clk_i);
      iwb_stb_o = 0;
      @(posedge clk_i); // Wait for next clock cycle
    end
  endtask

  // Test PRNG functionality
  initial begin
    // Wait for reset to settle
    @(negedge rst_i);
    #(CLK_PERIOD);

    // Test PRNG reset
    write_iwb(20'hFFD4, 16'h0001); // Command to reset PRNG

    // Wait for PRNG reset to take effect
    #(CLK_PERIOD);

    // Check PRNG state after reset
    read_iwb(20'hFFD4); // Read PRNG value

    // Wait for acknowledgment
    @(posedge clk_i);
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_PRNG] PRNG read acknowledgment not received");
    end

    // Check if PRNG is in zero state
    if (iwb_dat_i !== 16'h0000) begin
      $fatal(1, "FAIL: [REQ_PRNG] PRNG did not reset to zero state");
    end

    // Test PRNG operation
    // Allow PRNG to operate for a few cycles
    repeat (10) @(posedge clk_i);

    // Read PRNG value
    read_iwb(20'hFFD4); // Read PRNG value

    // Wait for acknowledgment
    @(posedge clk_i);
    if (!iwb_ack_i) begin
      $fatal(1, "FAIL: [REQ_PRNG] PRNG read acknowledgment not received");
    end

    // Check if PRNG value is not zero
    if (iwb_dat_i === 16'h0000) begin
      $fatal(1, "FAIL: [REQ_PRNG] PRNG value is zero after operation");
    end

    // If all checks pass
    $display("PASS: [REQ_PRNG]");
    $finish;
  end

endmodule
