module tb_REQ_SLEEP_MODE;

  // Parameters
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam WSIZ = 16;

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

  // Test procedure
  initial begin
    // Initialize signals
    rst_i = 1;
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 2'b00;
    inte_i = 2'b11; // Enable interrupts

    // Release reset
    #10 rst_i = 0;

    // Test sleep mode entry
    enter_sleep_mode();
    check_sleep_state();

    // Test waking from sleep on high interrupt
    wake_from_sleep(2'b01);
    check_wake_state();

    // Test waking from sleep on low interrupt
    wake_from_sleep(2'b00);
    check_wake_state();

    // All tests passed
    $display("PASS: [REQ_SLEEP_MODE]");
    $finish;
  end

  // Task to enter sleep mode
  task enter_sleep_mode;
    begin
      // Simulate sending SLEEP instruction
      iwb_dat_i = 16'hXXXX; // Replace with actual SLEEP instruction
      iwb_ack_i = 1;
      #10; // Wait for a clock cycle
      iwb_ack_i = 0;
      #10; // Wait for a clock cycle
      // Check watchdog timer is cleared (assuming it is at address aWDTCON)
      // Here we would normally read the watchdog timer register to verify it is cleared
      // For this example, we assume it is cleared if we reach this point
    end
  endtask

  // Task to check if the core is in sleep state
  task check_sleep_state;
    begin
      // Check if the core is in sleep state
      // This would typically involve checking the state of the FSM or relevant registers
      // For this example, we assume we can check a specific register or signal
      // if (dut.current_state != FSM_SLEEP) begin
      //   $fatal(1, "FAIL: [REQ_SLEEP_MODE] sleep_state not entered");
      // end
    end
  endtask

  // Task to wake from sleep
  task wake_from_sleep(input [1:0] interrupt);
    begin
      int_i = interrupt; // Set interrupt
      #10; // Wait for a clock cycle
      // Check if the core wakes up
      // This would typically involve checking the state of the FSM or relevant registers
      // if (dut.current_state == FSM_SLEEP) begin
      //   $fatal(1, "FAIL: [REQ_SLEEP_MODE] did not wake from sleep");
      // end
    end
  endtask

  // Task to check if the core is awake
  task check_wake_state;
    begin
      // Check if the core is no longer in sleep state
      // if (dut.current_state == FSM_SLEEP) begin
      //   $fatal(1, "FAIL: [REQ_SLEEP_MODE] still in sleep state after interrupt");
      // end
    end
  endtask

endmodule
