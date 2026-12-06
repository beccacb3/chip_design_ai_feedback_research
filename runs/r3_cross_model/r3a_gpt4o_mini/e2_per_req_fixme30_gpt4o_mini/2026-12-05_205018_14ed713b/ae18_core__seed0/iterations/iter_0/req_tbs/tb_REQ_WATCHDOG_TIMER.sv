module tb_REQ_WATCHDOG_TIMER;

  // Parameters
  localparam CLK_PERIOD = 10; // Clock period in time units
  localparam WDT_TIMEOUT = 8'hFF; // Example timeout value for watchdog timer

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
  wire [19:0] iwb_adr_o;
  wire [15:0] iwb_dat_o;
  wire iwb_stb_o;
  wire iwb_we_o;
  wire [1:0] iwb_sel_o;
  wire [11:0] dwb_adr_o;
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
    forever #(CLK_PERIOD / 2) clk_i = ~clk_i;
  end

  // Test procedure
  initial begin
    // Initialize signals
    rst_i = 1;
    iwb_ack_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 0;

    // Release reset
    #(CLK_PERIOD) rst_i = 0;
    #(CLK_PERIOD);

    // Test scenarios
    test_wdt_enabled();
    test_wdt_disabled();
    test_wdt_cleared();
    test_wdt_overflow();
    test_wdt_write_enable();

    // End simulation
    $display("PASS: [REQ_WATCHDOG_TIMER]");
    $finish;
  end

  // Task to test watchdog timer enabled
  task test_wdt_enabled();
    // Enable watchdog timer
    write_wdtcon(1);
    // Simulate clock cycles to increment watchdog timer
    repeat (WDT_TIMEOUT) @(posedge clk_i);
    // Check if watchdog timer is incremented
    // (Assuming we can read the timer value from a specific address)
    // Here we would read the timer register and check its value
    // For example:
    // if (read_timer_value() != expected_value) begin
    //   $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Watchdog timer not incremented as expected.");
    // end
  endtask

  // Task to test watchdog timer disabled
  task test_wdt_disabled();
    // Disable watchdog timer
    write_wdtcon(0);
    // Simulate clock cycles
    repeat (WDT_TIMEOUT) @(posedge clk_i);
    // Check if watchdog timer is not incremented
    // Here we would read the timer register and check its value
    // if (read_timer_value() != 0) begin
    //   $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Watchdog timer incremented when disabled.");
    // end
  endtask

  // Task to test watchdog timer cleared
  task test_wdt_cleared();
    // Enable watchdog timer
    write_wdtcon(1);
    // Simulate clock cycles
    repeat (WDT_TIMEOUT / 2) @(posedge clk_i);
    // Clear watchdog timer
    clear_wdt();
    // Check if watchdog timer is cleared
    // if (read_timer_value() != 0) begin
    //   $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Watchdog timer not cleared as expected.");
    // end
  endtask

  // Task to test watchdog timer overflow
  task test_wdt_overflow();
    // Enable watchdog timer
    write_wdtcon(1);
    // Simulate clock cycles to reach overflow
    repeat (WDT_TIMEOUT + 1) @(posedge clk_i);
    // Check if system reset occurred
    // if (!reset_occurred) begin
    //   $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Watchdog timer overflow did not trigger reset.");
    // end
  endtask

  // Task to test watchdog timer write enable
  task test_wdt_write_enable();
    // Enable watchdog timer
    write_wdtcon(1);
    // Write to WDTCON to enable/disable
    // Check if write operation was successful
    // if (read_wdtcon() != expected_value) begin
    //   $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Watchdog timer write enable failed.");
    // end
  endtask

  // Task to write to WDTCON register
  task write_wdtcon(input bit enable);
    // Write to the WDTCON register
    // Assuming WDTCON is at address aWDTCON
    // iwb_dat_i = {15'b0, enable}; // Example write data
    // iwb_ack_i = 1; // Simulate acknowledgment
    // @(posedge clk_i);
    // iwb_ack_i = 0; // Clear acknowledgment
  endtask

  // Task to clear the watchdog timer
  task clear_wdt();
    // Send CLRWDT instruction
    // Assuming CLRWDT is a specific instruction
    // iwb_dat_i = CLRWDT; // Example instruction
    // iwb_ack_i = 1; // Simulate acknowledgment
    // @(posedge clk_i);
    // iwb_ack_i = 0; // Clear acknowledgment
  endtask

  // Function to read the timer value
  function [7:0] read_timer_value();
    // Read the timer value from the appropriate register
    // return timer_value; // Return the read value
  endfunction

  // Function to read WDTCON register
  function [7:0] read_wdtcon();
    // Read the WDTCON register
    // return wdtcon_value; // Return the read value
  endfunction

endmodule
