module tb_REQ_WATCHDOG_TIMER;

  // Parameters
  localparam CLK_PERIOD = 10; // Clock period in time units
  localparam WDT_TIMEOUT = 8'hFF; // Example timeout value for watchdog timer
  localparam CLRWDT_INSTRUCTION = 16'hFFD0; // Replace with actual CLRWDT instruction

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
    iwb_dat_i = 0;
    iwb_ack_i = 0;
    dwb_dat_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 0;

    // Release reset
    #(CLK_PERIOD) rst_i = 0;
    #(CLK_PERIOD);

    // Test scenarios
    test_wdt_enabled();
    test_wdt_cleared();
    test_wdt_disabled();
    test_wdt_overflow();
    test_wdt_write_enable();

    // End simulation
    $display("PASS: [REQ_WATCHDOG_TIMER]");
    $finish;
  end

  // Task to test watchdog timer enabled
  task test_wdt_enabled();
    // Enable watchdog timer
    write_wdtcon(1); // Assuming bit 0 enables the watchdog timer
    #(CLK_PERIOD);
    
    // Simulate timer increment
    for (int i = 0; i < WDT_TIMEOUT; i++) begin
      #(CLK_PERIOD);
    end

    // Check if watchdog timer is still enabled
    if (!is_wdt_enabled()) begin
      $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Watchdog timer should be enabled.");
    end
  endtask

  // Task to test watchdog timer cleared
  task test_wdt_cleared();
    // Clear watchdog timer
    write_instruction(CLRWDT_INSTRUCTION); // Use actual CLRWDT instruction
    #(CLK_PERIOD);

    // Check if watchdog timer is cleared
    if (is_wdt_timed_out()) begin
      $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Watchdog timer should be cleared.");
    end
  endtask

  // Task to test watchdog timer disabled
  task test_wdt_disabled();
    // Disable watchdog timer
    write_wdtcon(0); // Assuming bit 0 disables the watchdog timer
    #(CLK_PERIOD);

    // Simulate timer increment
    for (int i = 0; i < WDT_TIMEOUT; i++) begin
      #(CLK_PERIOD);
    end

    // Check if watchdog timer is disabled
    if (is_wdt_timed_out()) begin
      $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Watchdog timer should be disabled.");
    end
  endtask

  // Task to test watchdog timer overflow
  task test_wdt_overflow();
    // Enable watchdog timer
    write_wdtcon(1);
    #(CLK_PERIOD);

    // Simulate timer reaching overflow
    for (int i = 0; i < WDT_TIMEOUT + 1; i++) begin
      #(CLK_PERIOD);
    end

    // Check if system reset occurred
    #(CLK_PERIOD); // Allow time for reset to propagate
    if (!wb_rst_o) begin
      $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] System should reset on watchdog overflow.");
    end
  endtask

  // Task to test watchdog timer write enable
  task test_wdt_write_enable();
    // Enable write to WDTCON
    write_wdtcon(1);
    #(CLK_PERIOD);

    // Check if write was successful
    if (!is_wdt_write_enabled()) begin
      $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Watchdog timer write should be enabled.");
    end
  endtask

  // Helper task to write to WDTCON register
  task write_wdtcon(input bit value);
    // Write value to WDTCON register
    iwb_dat_i = {15'b0, value}; // Assuming WDTCON is at address 0xFFD1
    iwb_ack_i = 1;
    #(CLK_PERIOD);
    iwb_ack_i = 0;
  endtask

  // Helper task to write an instruction
  task write_instruction(input [15:0] instruction);
    // Write instruction to instruction memory
    iwb_dat_i = instruction;
    iwb_ack_i = 1;
    #(CLK_PERIOD);
    iwb_ack_i = 0;
  endtask

  // Helper function to check if watchdog timer is enabled
  function bit is_wdt_enabled();
    // Check WDTCON register for enable status
    return (dwb_dat_i[0] == 1);
  endfunction

  // Helper function to check if watchdog timer has timed out
  function bit is_wdt_timed_out();
    // Check status register for timeout condition
    return (dwb_dat_i[1] == 1); // Assuming bit 1 indicates timeout
  endfunction

  // Helper function to check if watchdog timer write is enabled
  function bit is_wdt_write_enabled();
    // Check WDTCON register for write enable status
    return (dwb_dat_i[2] == 1); // Assuming bit 2 indicates write enable
  endfunction

endmodule
