module tb_REQ_INTERRUPT_HANDLING;

  // Parameters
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
    forever #5 clk_i = ~clk_i; // 100MHz clock
  end

  // Test procedure
  initial begin
    // Reset DUT
    rst_i = 1;
    #10;
    rst_i = 0;
    #10;

    // Test scenarios
    test_interrupt_handling();
    
    // End simulation
    $display("PASS: [REQ_INTERRUPT_HANDLING]");
    $finish;
  end

  // Task to test interrupt handling
  task test_interrupt_handling();
    // Scenario 1: High interrupt pending
    int_i = 2'b01; // High interrupt
    inte_i = 2'b11; // Enable all interrupts
    #20; // Allow time for DUT to process
    check_state(4'h2, "High interrupt pending not handled"); // FSM_ISRH

    // Scenario 2: Low interrupt pending
    int_i = 2'b10; // Low interrupt
    #20; // Allow time for DUT to process
    check_state(4'h1, "Low interrupt pending not handled"); // FSM_ISRL

    // Scenario 3: High interrupt active
    int_i = 2'b01; // High interrupt
    #20; // Allow time for DUT to process
    check_state(4'h2, "High interrupt active not handled"); // FSM_ISRH

    // Scenario 4: Low interrupt active
    int_i = 2'b10; // Low interrupt
    #20; // Allow time for DUT to process
    check_state(4'h1, "Low interrupt active not handled"); // FSM_ISRL

    // Scenario 5: Interrupt return
    int_i = 2'b00; // No interrupt
    #20; // Allow time for DUT to process
    check_state(4'h0, "Interrupt return not handled"); // FSM_RUN

    // Scenario 6: Interrupt call save
    int_i = 2'b01; // High interrupt
    inte_i = 2'b11; // Enable all interrupts
    #20; // Allow time for DUT to process
    check_state(4'h2, "Interrupt call save not handled"); // FSM_ISRH
  endtask

  // Function to check the current state of the DUT
  function void check_state(input logic [3:0] expected_state, input string reason);
    // Assuming we have a way to read the current state from the DUT
    // This is a placeholder for the actual state checking mechanism
    logic [3:0] current_state; // Placeholder for current state
    current_state = dut.rFSM; // Replace with actual state access

    if (current_state !== expected_state) begin
      $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] %s", reason);
    end
  endfunction

endmodule
