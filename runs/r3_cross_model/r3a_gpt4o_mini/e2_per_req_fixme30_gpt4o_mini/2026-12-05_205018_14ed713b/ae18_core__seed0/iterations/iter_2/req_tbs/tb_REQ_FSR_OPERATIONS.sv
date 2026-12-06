module tb_REQ_FSR_OPERATIONS;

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
    forever #5 clk_i = ~clk_i; // 10 time units clock period
  end

  // Reset procedure
  initial begin
    rst_i = 1;
    #15;
    rst_i = 0;
  end

  // Test procedure
  initial begin
    // Initialize inputs
    iwb_dat_i = 0;
    iwb_ack_i = 0;
    dwb_dat_i = 0;
    dwb_ack_i = 0;
    int_i = 0;
    inte_i = 0;

    // Wait for reset to complete
    @(negedge rst_i);

    // Initialize FSRs to known values
    initialize_fsr();

    // Test cases for FSR operations
    test_fsr_operations();

    // If all tests pass
    $display("PASS: [REQ_FSR_OPERATIONS]");
    $finish;
  end

  // Task to initialize FSRs
  task initialize_fsr();
    // Example initialization, adjust as necessary
    iwb_dat_i = {MXFSR_NORM, 8'h00}; // Set FSRs to a known state
    iwb_ack_i = 1; // Acknowledge instruction
    @(posedge clk_i);
    iwb_ack_i = 0; // De-assert acknowledgment
  endtask

  // Task to perform FSR operations tests
  task test_fsr_operations();
    // Local variables
    reg [15:0] expected_value;
    reg [15:0] actual_value;

    // Define a reusable procedure for testing FSR operations
    task perform_fsr_operation(input [15:0] instruction, input integer fsr_num, input [15:0] expected);
      @(posedge clk_i);
      iwb_dat_i = instruction; // Load instruction
      iwb_ack_i = 1; // Acknowledge instruction
      @(posedge clk_i);
      iwb_ack_i = 0; // De-assert acknowledgment
      actual_value = read_fsr(fsr_num); // Read FSR value
      if (actual_value !== expected) 
        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR operation failed for FSR%d, expected: %h, actual: %h", fsr_num, expected, actual_value);
    endtask

    // Test FSR0 Post Increment
    perform_fsr_operation({MXFSR_POSTINC0, 8'h00}, 0, 16'h0001);
    // Test FSR1 Post Increment
    perform_fsr_operation({MXFSR_POSTINC1, 8'h00}, 1, 16'h0001);
    // Test FSR2 Post Increment
    perform_fsr_operation({MXFSR_POSTINC2, 8'h00}, 2, 16'h0001);
    // Test FSR0 Post Decrement
    perform_fsr_operation({MXFSR_POSTDEC0, 8'h00}, 0, 16'hFFFF);
    // Test FSR1 Post Decrement
    perform_fsr_operation({MXFSR_POSTDEC1, 8'h00}, 1, 16'hFFFF);
    // Test FSR2 Post Decrement
    perform_fsr_operation({MXFSR_POSTDEC2, 8'h00}, 2, 16'hFFFF);
    // Test FSR0 Pre Increment
    perform_fsr_operation({MXFSR_PREINC0, 8'h00}, 0, 16'h0001);
    // Test FSR1 Pre Increment
    perform_fsr_operation({MXFSR_PREINC1, 8'h00}, 1, 16'h0001);
    // Test FSR2 Pre Increment
    perform_fsr_operation({MXFSR_PREINC2, 8'h00}, 2, 16'h0001);
    // Test LFSR to FSR0
    perform_fsr_operation({MXALU_LFSR, 8'h00}, 0, 16'h0001);
    // Test LFSR to FSR1
    perform_fsr_operation({MXALU_LFSR, 8'h01}, 1, 16'h0001);
    // Test LFSR to FSR2
    perform_fsr_operation({MXALU_LFSR, 8'h02}, 2, 16'h0001);
    // Test Write FSR0 High
    perform_fsr_operation({MXBSR_BSR, 8'h00}, 0, 16'h0001);
    // Test Write FSR1 Low
    perform_fsr_operation({MXBSR_BSA, 8'h01}, 1, 16'h0001);
    // Test Write FSR2 High
    perform_fsr_operation({MXBSR_BSR, 8'h02}, 2, 16'h0001);
  endtask

  // Function to read FSR values
  function [15:0] read_fsr(input integer fsr_num);
    // Replace with actual read logic from DUT
    case (fsr_num)
      0: read_fsr = dut.iwb_dat_i; // Example read logic for FSR0
      1: read_fsr = dut.iwb_dat_i; // Example read logic for FSR1
      2: read_fsr = dut.iwb_dat_i; // Example read logic for FSR2
      default: read_fsr = 16'h0000;
    endcase
  endfunction

endmodule
