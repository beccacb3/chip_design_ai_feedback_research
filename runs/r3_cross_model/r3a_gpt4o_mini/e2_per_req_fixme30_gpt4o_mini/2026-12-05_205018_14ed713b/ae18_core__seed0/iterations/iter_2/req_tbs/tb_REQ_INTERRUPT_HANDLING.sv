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
    #15 rst_i = 0; // Release reset after 15 time units
    run_tests();
  end

  // Test scenarios
  task run_tests();
    // Test high interrupt pending
    test_high_interrupt_pending();
    // Test low interrupt pending
    test_low_interrupt_pending();
    // Test high interrupt active
    test_high_interrupt_active();
    // Test low interrupt active
    test_low_interrupt_active();
    // Test interrupt return
    test_interrupt_return();
    // Test interrupt call save
    test_interrupt_call_save();
    
    $display("PASS: [REQ_INTERRUPT_HANDLING]");
    $finish;
  endtask

  // Test high interrupt pending
  task test_high_interrupt_pending();
    int_i = 2'b01; // High interrupt pending
    inte_i = 2'b11; // Enable interrupts
    #10; // Wait for a clock cycle
    if (dut.rFSM !== dut.FSM_ISRH) 
      $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High interrupt pending not handled correctly.");
  endtask

  // Test low interrupt pending
  task test_low_interrupt_pending();
    int_i = 2'b10; // Low interrupt pending
    inte_i = 2'b11; // Enable interrupts
    #10; // Wait for a clock cycle
    if (dut.rFSM !== dut.FSM_ISRL) 
      $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Low interrupt pending not handled correctly.");
  endtask

  // Test high interrupt active
  task test_high_interrupt_active();
    int_i = 2'b01; // High interrupt active
    inte_i = 2'b11; // Enable interrupts
    #10; // Wait for a clock cycle
    if (dut.rFSM !== dut.FSM_ISRH) 
      $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High interrupt active not handled correctly.");
  endtask

  // Test low interrupt active
  task test_low_interrupt_active();
    int_i = 2'b10; // Low interrupt active
    inte_i = 2'b11; // Enable interrupts
    #10; // Wait for a clock cycle
    if (dut.rFSM !== dut.FSM_ISRL) 
      $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Low interrupt active not handled correctly.");
  endtask

  // Test interrupt return
  task test_interrupt_return();
    // Simulate returning from interrupt
    int_i = 2'b00; // No interrupt
    #10; // Wait for a clock cycle
    if (dut.rFSM !== dut.FSM_RUN) 
      $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Interrupt return not handled correctly.");
  endtask

  // Test interrupt call save
  task test_interrupt_call_save();
    int_i = 2'b01; // High interrupt pending
    inte_i = 2'b11; // Enable interrupts
    #10; // Wait for a clock cycle
    // Check if context is saved
    reg [ISIZ-1:0] expected_pc = dut.rPCU; // Store expected PC before interrupt
    if (dut.rPCU === expected_pc) // Check if context is saved correctly
      $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Context not saved correctly during interrupt.");
  endtask

endmodule
