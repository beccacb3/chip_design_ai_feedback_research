module tb_REQ_SLEEP_MODE;

  // Parameters
  localparam ISIZ = 20;
  localparam DSIZ = 12;
  localparam WSIZ = 16;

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

    // Reset DUT
    #10 rst_i = 0;
    #10 rst_i = 1;

    // Test sleep mode entry
    enter_sleep_mode();
    check_sleep_state();

    // Test waking from sleep on high interrupt
    wake_from_sleep(2'b01);
    
    // Test waking from sleep on low interrupt
    wake_from_sleep(2'b00);

    // If all checks pass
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

      // Check watchdog timer cleared
      // Assuming watchdog timer register is at address aWDTCON
      // Read watchdog timer register
      read_memory(aWDTCON, 8'h00); // Expecting cleared value
      if (dwb_dat_i !== 8'h00) begin
        $fatal(1, "FAIL: [REQ_SLEEP_MODE] Watchdog timer not cleared on sleep entry");
      end
    end
  endtask

  // Task to check if in sleep state
  task check_sleep_state;
    begin
      // Check if the core is in sleep state
      // Assuming status register is at address aSTATUS
      read_memory(aSTATUS, 8'h00); // Check status register
      if (dwb_dat_i[3:0] !== 4'b0011) begin // Assuming sleep state is represented by 0011
        $fatal(1, "FAIL: [REQ_SLEEP_MODE] Core not in sleep state");
      end
    end
  endtask

  // Task to wake from sleep
  task wake_from_sleep(input [1:0] interrupt);
    begin
      // Simulate interrupt
      int_i = interrupt;
      #10; // Wait for a clock cycle

      // Check if core wakes up
      read_memory(aSTATUS, 8'h00); // Check status register
      if (dwb_dat_i[3:0] !== 4'b0000) begin // Assuming awake state is represented by 0000
        $fatal(1, "FAIL: [REQ_SLEEP_MODE] Core did not wake from sleep");
      end

      // Clear interrupt
      int_i = 2'b00;
    end
  endtask

  // Task to read memory
  task read_memory(input [15:0] address, input [7:0] expected_value);
    begin
      // Set address and strobe
      dwb_adr_o = address[DSIZ-1:0];
      dwb_stb_o = 1;
      #10; // Wait for a clock cycle
      dwb_stb_o = 0;

      // Wait for acknowledgment
      while (!dwb_ack_i) begin
        #5;
      end

      // Check the read value
      if (dwb_dat_i !== expected_value) begin
        $fatal(1, "FAIL: [REQ_SLEEP_MODE] Memory read mismatch at address %h, expected %h, got %h", address, expected_value, dwb_dat_i);
      end
    end
  endtask

endmodule
