module tb_REQ_WATCHDOG_TIMER;

  // Parameters
  localparam CLK_PERIOD = 10; // Clock period in time units
  localparam WDT_TIMEOUT = 8'hFF; // Example timeout value for watchdog timer
  localparam CLRWDT_OPCODE = 16'hXXXX; // Replace with actual opcode for CLRWDT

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
    #(CLK_PERIOD) rst_i = 1;

    // Test scenarios
    test_wdt_enabled();
    test_wdt_disabled();
    test_wdt_cleared();
    test_wdt_overflow();
    test_wdt_write_enable();

    $display("PASS: [REQ_WATCHDOG_TIMER]");
    $finish;
  end

  // Task to test watchdog timer enabled
  task test_wdt_enabled();
    write_wdtcon(1);
    repeat (WDT_TIMEOUT) @(posedge clk_i);
    if (wb_rst_o !== 0) begin
      $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Watchdog timer should be enabled.");
    end
  endtask

  // Task to test watchdog timer disabled
  task test_wdt_disabled();
    write_wdtcon(0);
    repeat (WDT_TIMEOUT) @(posedge clk_i);
    if (wb_rst_o !== 0) begin
      $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Watchdog timer should be disabled.");
    end
  endtask

  // Task to test watchdog timer cleared
  task test_wdt_cleared();
    write_wdtcon(1);
    repeat (WDT_TIMEOUT / 2) @(posedge clk_i);
    clear_wdt();
    if (wb_rst_o !== 0) begin
      $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Watchdog timer should be cleared.");
    end
  endtask

  // Task to test watchdog timer overflow
  task test_wdt_overflow();
    write_wdtcon(1);
    repeat (WDT_TIMEOUT + 1) @(posedge clk_i);
    if (wb_rst_o === 0) begin
      $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Watchdog timer overflow did not trigger reset.");
    end
  endtask

  // Task to test watchdog timer write enable
  task test_wdt_write_enable();
    write_wdtcon(1);
    @(posedge clk_i); // Wait for the next clock edge
    if (dwb_dat_o !== 1) begin
      $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Watchdog timer write enable failed.");
    end
  endtask

  // Task to write to WDTCON register
  task write_wdtcon(input bit enable);
    reg [7:0] temp_dat;
    dwb_we_o = 1;
    temp_dat = {7'b0, enable}; // Assuming enable is the LSB
    dwb_dat_o = temp_dat;
    dwb_adr_o = 12'hFFD; // Address for WDTCON
    dwb_stb_o = 1;
    @(posedge clk_i);
    dwb_stb_o = 0;
    @(posedge clk_i);
  endtask

  // Task to clear the watchdog timer
  task clear_wdt();
    iwb_we_o = 1;
    iwb_dat_o = CLRWDT_OPCODE; // Send CLRWDT instruction
    iwb_stb_o = 1;
    @(posedge clk_i);
    iwb_stb_o = 0;
    @(posedge clk_i);
  endtask

endmodule
