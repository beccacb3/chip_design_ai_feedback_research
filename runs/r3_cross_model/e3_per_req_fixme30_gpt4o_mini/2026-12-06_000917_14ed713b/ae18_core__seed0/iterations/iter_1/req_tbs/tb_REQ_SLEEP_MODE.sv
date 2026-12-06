module tb_REQ_SLEEP_MODE;

  // Parameters
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam SLEEP_OPCODE = 16'hXXXX; // Replace with actual SLEEP instruction opcode

  // DUT signals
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
    forever #5 clk_i = ~clk_i; // 100MHz clock
  end

  // Reset and stimulus generation
  initial begin
    rst_i = 1;
    #15 rst_i = 0; // Release reset after 15 time units
    #10;
    test_sleep_mode();
    #10;
    $display("PASS: [REQ_SLEEP_MODE]");
    $finish;
  end

  // Test sleep mode scenarios
  task test_sleep_mode();
    // Scenario 1: Enter sleep mode
    @(posedge clk_i);
    iwb_dat_i = SLEEP_OPCODE; // Use actual SLEEP instruction opcode
    iwb_ack_i = 1; // Acknowledge instruction fetch
    @(posedge clk_i);
    if (dut.rFSM !== dut.FSM_SLEEP) begin
      $fatal(1, "FAIL: [REQ_SLEEP_MODE] sleep_entered: FSM did not enter sleep mode");
    end

    // Scenario 2: Verify core is in sleep state
    @(posedge clk_i);
    if (dut.rPCU !== 0) begin
      $fatal(1, "FAIL: [REQ_SLEEP_MODE] sleep_state: Program Counter should not change in sleep mode");
    end

    // Scenario 3: Wake from sleep on high interrupt
    @(posedge clk_i);
    int_i = 2'b01; // Simulate high interrupt
    @(posedge clk_i);
    if (dut.rFSM === dut.FSM_SLEEP) begin
      $fatal(1, "FAIL: [REQ_SLEEP_MODE] wake_from_sleep_high: FSM did not exit sleep mode on high interrupt");
    end

    // Scenario 4: Wake from sleep on low interrupt
    @(posedge clk_i);
    int_i = 2'b00; // Clear interrupt
    @(posedge clk_i);
    if (dut.rFSM === dut.FSM_SLEEP) begin
      $fatal(1, "FAIL: [REQ_SLEEP_MODE] wake_from_sleep_low: FSM did not exit sleep mode on low interrupt");
    end
  endtask

endmodule
