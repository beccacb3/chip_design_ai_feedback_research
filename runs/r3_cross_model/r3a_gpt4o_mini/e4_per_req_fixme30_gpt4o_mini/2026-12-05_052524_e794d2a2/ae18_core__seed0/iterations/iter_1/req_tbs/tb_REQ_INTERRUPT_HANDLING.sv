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
    forever #5 clk_i = ~clk_i; // 10 time units clock period
  end

  // Reset and stimulus generation
  initial begin
    rst_i = 1;
    int_i = 2'b00;
    inte_i = 2'b11; // Enable both interrupts
    iwb_ack_i = 0;
    dwb_ack_i = 0;

    #10 rst_i = 0; // Release reset
    #10 test_interrupt_handling();
    $display("PASS: [REQ_INTERRUPT_HANDLING]"); 
    $finish;
  end

  // Test interrupt handling
  task test_interrupt_handling();
    // Test high interrupt pending
    int_i = 2'b01; // High interrupt pending
    inte_i = 2'b11; // Enable interrupts
    #10;
    check_interrupt_state(2'b01); // Check for high interrupt state

    // Test low interrupt pending
    int_i = 2'b10; // Low interrupt pending
    #10;
    check_interrupt_state(2'b10); // Check for low interrupt state

    // Test high interrupt active
    int_i = 2'b01; // High interrupt active
    #10;
    check_interrupt_state(2'b01); // Check for high interrupt state

    // Test low interrupt active
    int_i = 2'b10; // Low interrupt active
    #10;
    check_interrupt_state(2'b10); // Check for low interrupt state

    // Test interrupt return
    int_i = 2'b00; // No interrupt
    #10;
    check_interrupt_return();

    // Test interrupt call save
    int_i = 2'b01; // High interrupt pending
    #10;
    check_interrupt_call_save();
  endtask

  // Check interrupt state
  task check_interrupt_state(input [1:0] expected_state);
    // Assuming we have a way to read the current FSM state from the DUT
    // This is a placeholder for the actual state checking mechanism
    // Replace with actual state checking logic
    if (/* current_state != expected_state */) begin
      $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Expected state %0h, got %0h", expected_state, /* current_state */);
    end
  endtask

  // Check interrupt return
  task check_interrupt_return();
    // Placeholder for checking the context restoration after interrupt
    // Replace with actual context checking logic
    if (/* context not restored correctly */) begin
      $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Context not restored after interrupt return");
    end
  endtask

  // Check interrupt call save
  task check_interrupt_call_save();
    // Placeholder for checking the context save during interrupt
    // Replace with actual context checking logic
    if (/* context not saved correctly */) begin
      $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Context not saved during interrupt call");
    end
  endtask

endmodule
