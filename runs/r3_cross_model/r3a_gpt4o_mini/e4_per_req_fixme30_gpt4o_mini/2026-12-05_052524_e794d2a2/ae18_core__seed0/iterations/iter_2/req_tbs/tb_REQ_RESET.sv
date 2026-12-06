module tb_REQ_RESET;

  // Parameters for DUT
  localparam ISIZ = 20;
  localparam DSIZ = 12;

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

  // Reset and state checking
  initial begin
    // Initialize inputs
    rst_i = 0;
    iwb_dat_i = 16'h0000;
    iwb_ack_i = 0;
    dwb_dat_i = 8'h00;
    dwb_ack_i = 0;
    int_i = 2'b00;
    inte_i = 2'b00;

    // Test reset behavior
    reset_asserted();
    internal_reset_asserted();
    reset_released();

    $display("PASS: [REQ_RESET]");
    $finish;
  end

  // Task to assert reset and check wb_rst_o
  task reset_asserted;
    begin
      rst_i = 1; // Assert reset
      #10; // Wait for a few clock cycles

      // Check wb_rst_o is high during reset
      if (!wb_rst_o) begin
        $fatal(1, "FAIL: [REQ_RESET] wb_rst_o should be high during reset");
      end
    end
  endtask

  // Task to check internal state after reset
  task internal_reset_asserted;
    begin
      // Check internal states after reset
      #20; // Wait for internal state to stabilize

      // Check expected initial values of registers
      if (dut.rPCU !== 0) begin
        $fatal(1, "FAIL: [REQ_RESET] Program Counter not initialized to 0");
      end
      if (dut.rSTATUS_ !== 0) begin
        $fatal(1, "FAIL: [REQ_RESET] Status register not initialized to 0");
      end
      if (dut.rWDT !== 0) begin
        $fatal(1, "FAIL: [REQ_RESET] Watchdog timer not initialized to 0");
      end
      if (dut.rINTF !== 0) begin
        $fatal(1, "FAIL: [REQ_RESET] Interrupt flags not initialized to 0");
      end
      // Add checks for other internal states as necessary
      // Example:
      if (dut.rWREG !== 0) begin
        $fatal(1, "FAIL: [REQ_RESET] Working register not initialized to 0");
      end
      if (dut.rBSR !== 0) begin
        $fatal(1, "FAIL: [REQ_RESET] Bank Select Register not initialized to 0");
      end
      // Continue for other registers...
    end
  endtask

  // Task to release reset and check wb_rst_o
  task reset_released;
    begin
      rst_i = 0; // Release reset
      #10; // Wait for a few clock cycles

      // Check wb_rst_o is low after reset is released
      if (wb_rst_o) begin
        $fatal(1, "FAIL: [REQ_RESET] wb_rst_o should be low after reset is released");
      end

      // Additional checks can be added here to verify state after reset release
    end
  endtask

endmodule
