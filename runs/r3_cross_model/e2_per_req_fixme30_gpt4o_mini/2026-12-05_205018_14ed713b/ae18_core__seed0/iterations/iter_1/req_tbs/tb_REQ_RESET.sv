module tb_REQ_RESET;

  // Parameters for DUT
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
  logic wb_clk_o;
  logic wb_rst_o;

  // Expected initial values
  logic [15:0] expected_wdt_value = 16'h0000; // Example expected value for watchdog timer
  logic [3:0] expected_fsm_state = 4'h0; // Example expected FSM state
  logic [ISIZ-1:0] expected_pc_value = 20'h00000; // Example expected program counter value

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

  // Reset and test procedure
  initial begin
    // Initialize signals
    rst_i = 1; // Assert reset
    #10; // Wait for a few clock cycles
    rst_i = 0; // Release reset
    #10; // Wait for a few clock cycles

    // Check wb_rst_o during reset
    if (!wb_rst_o) begin
      $fatal(1, "FAIL: [REQ_RESET] wb_rst_o should be high during reset");
    end

    // Wait for a clock cycle after releasing reset
    #10;

    // Check if wb_rst_o is low after reset is released
    if (wb_rst_o) begin
      $fatal(1, "FAIL: [REQ_RESET] wb_rst_o should be low after reset is released");
    end

    // Check internal states after reset
    // Check watchdog timer initialization
    if (dut.rWDT !== expected_wdt_value) begin
      $fatal(1, "FAIL: [REQ_RESET] Watchdog timer not initialized correctly");
    end

    // Check FSM state initialization
    if (dut.rFSM !== expected_fsm_state) begin
      $fatal(1, "FAIL: [REQ_RESET] FSM state not initialized correctly");
    end

    // Check program counter initialization
    if (dut.rPCU !== expected_pc_value) begin
      $fatal(1, "FAIL: [REQ_RESET] Program Counter not initialized correctly");
    end

    // If all checks pass
    $display("PASS: [REQ_RESET]");
    $finish;
  end

endmodule
