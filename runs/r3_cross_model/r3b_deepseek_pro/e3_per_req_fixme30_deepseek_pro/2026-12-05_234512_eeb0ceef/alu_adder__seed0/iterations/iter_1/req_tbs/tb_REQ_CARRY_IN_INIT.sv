module tb_REQ_CARRY_IN_INIT;

  // Testbench parameters
  localparam ADDER_WIDTH = 8;

  // DUT signals
  logic [ADDER_WIDTH-1:0] x;
  logic [ADDER_WIDTH-1:0] y;
  logic                   carry_in;
  logic                   ORsel;
  logic                   XORsel;
  logic [ADDER_WIDTH-1:0] xor_result;
  logic [ADDER_WIDTH-1:0] or_result;
  logic [ADDER_WIDTH-1:0] and_result;
  logic [ADDER_WIDTH:0]   carry_out;
  logic [ADDER_WIDTH-1:0] z;

  // DUT instantiation
  alu_adder #(
    .ADDER_WIDTH(ADDER_WIDTH)
  ) dut (
    .x          (x),
    .y          (y),
    .carry_in   (carry_in),
    .ORsel      (ORsel),
    .XORsel     (XORsel),
    .carry_out  (carry_out),
    .xor_result (xor_result),
    .or_result  (or_result),
    .and_result (and_result),
    .z          (z)
  );

  // Function to compute expected z for simple addition (XORsel=1, ORsel=1)
  // This models: z[i] = XxorY[i] ^ carry_out[i] when XORsel=1
  // carry_out[i+1] = XandY[i] | (XorY[i] & carry_out[i]) when ORsel=1
  function automatic logic [ADDER_WIDTH-1:0] expected_adder_z(
    input logic [ADDER_WIDTH-1:0] x_in,
    input logic [ADDER_WIDTH-1:0] y_in,
    input logic carry_in_in
  );
    logic [ADDER_WIDTH:0]   carry_chain;
    logic [ADDER_WIDTH-1:0] xxory;
    logic [ADDER_WIDTH-1:0] xandy;
    logic [ADDER_WIDTH-1:0] xory;
    integer i;

    xxory = x_in ^ y_in;
    xandy = x_in & y_in;
    xory  = x_in | y_in;

    carry_chain[0] = carry_in_in;
    for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
      expected_adder_z[i] = xxory[i] ^ carry_chain[i];
      carry_chain[i+1] = xandy[i] | (xory[i] & carry_chain[i]);
    end
  endfunction

  // Task to verify carry_in initializes the carry chain correctly
  // We check this by verifying the addition result z reflects carry_in influence
  // when the DUT is configured for standard addition (XORsel=1, ORsel=1)
  task automatic check_carry_init_via_addition(
    input string scenario_name,
    input logic carry_in_val,
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val
  );
    logic [ADDER_WIDTH-1:0] expected_z;
    logic [ADDER_WIDTH-1:0] xxory_local;
    logic [ADDER_WIDTH-1:0] xory_local;
    logic [ADDER_WIDTH-1:0] xandy_local;

    // Apply inputs with standard addition configuration
    x = x_val;
    y = y_val;
    carry_in = carry_in_val;
    ORsel = 1'b1;
    XORsel = 1'b1;

    // Wait for combinational propagation
    #1;

    // Compute expected values
    expected_z = expected_adder_z(x_val, y_val, carry_in_val);
    xxory_local = x_val ^ y_val;
    xory_local  = x_val | y_val;
    xandy_local = x_val & y_val;

    // Verify bitwise outputs are correct (sanity check)
    if (xor_result !== xxory_local) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: xor_result = %h, expected %h",
             scenario_name, xor_result, xxory_local);
    end
    if (or_result !== xory_local) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: or_result = %h, expected %h",
             scenario_name, or_result, xory_local);
    end
    if (and_result !== xandy_local) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: and_result = %h, expected %h",
             scenario_name, and_result, xandy_local);
    end

    // Verify z matches expected addition result
    // This confirms carry_in was correctly used to initialize the carry chain
    if (z !== expected_z) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: z = %h, expected %h (x=%h, y=%h, carry_in=%b)",
             scenario_name, z, expected_z, x_val, y_val, carry_in_val);
    end else begin
      $display("PASS: [REQ_CARRY_IN_INIT] %s: z = %h matches expected (carry_in=%b correctly initialized carry chain)",
               scenario_name, z, carry_in_val);
    end
  endtask

  // Task to verify carry_out[0] equals carry_in when carry generation is suppressed
  // This occurs when XandY[0]=0 and XorY[0]=0, meaning no carry generation at bit 0
  task automatic check_carry_out_lsb_equals_carry_in(
    input string scenario_name,
    input logic carry_in_val,
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val,
    input logic ORsel_val,
    input logic XORsel_val
  );
    // Apply inputs
    x = x_val;
    y = y_val;
    carry_in = carry_in_val;
    ORsel = ORsel_val;
    XORsel = XORsel_val;

    // Wait for combinational propagation
    #1;

    // When x[0]=0 and y[0]=0, XandY[0]=0 and XorY[0]=0
    // The carry_out[0] should retain carry_in since no carry is generated
    if (carry_out[0] !== carry_in_val) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b (carry_in = %b, x[0]=%b, y[0]=%b)",
             scenario_name, carry_out[0], carry_in_val, carry_in_val, x_val[0], y_val[0]);
    end else begin
      $display("PASS: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b matches carry_in = %b",
               scenario_name, carry_out[0], carry_in_val);
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize all inputs to known values
    x = '0;
    y = '0;
    carry_in = 1'b0;
    ORsel = 1'b0;
    XORsel = 1'b0;

    // Wait for initial propagation
    #1;

    $display("Starting REQ_CARRY_IN_INIT tests...");

    //========================================================================
    // Test 1: Verify carry_in initializes carry chain via addition result
    // Use standard addition mode (XORsel=1, ORsel=1) and check z output
    //========================================================================

    // carry_in = 0, various operands
    check_carry_init_via_addition("add_cin0_55_AA", 1'b0, 8'h55, 8'hAA);
    check_carry_init_via_addition("add_cin0_FF_00", 1'b0, 8'hFF, 8'h00);
    check_carry_init_via_addition("add_cin0_00_FF", 1'b0, 8'h00, 8'hFF);
    check_carry_init_via_addition("add_cin0_12_34", 1'b0, 8'h12, 8'h34);
    check_carry_init_via_addition("add_cin0_00_00", 1'b0, 8'h00, 8'h00);
    check_carry_init_via_addition("add_cin0_FF_FF", 1'b0, 8'hFF, 8'hFF);

    // carry_in = 1, various operands
    check_carry_init_via_addition("add_cin1_55_AA", 1'b1, 8'h55, 8'hAA);
    check_carry_init_via_addition("add_cin1_FF_00", 1'b1, 8'hFF, 8'h00);
    check_carry_init_via_addition("add_cin1_00_FF", 1'b1, 8'h00, 8'hFF);
    check_carry_init_via_addition("add_cin1_12_34", 1'b1, 8'h12, 8'h34);
    check_carry_init_via_addition("add_cin1_00_00", 1'b1, 8'h00, 8'h00);
    check_carry_init_via_addition("add_cin1_FF_FF", 1'b1, 8'hFF, 8'hFF);

    //========================================================================
    // Test 2: Directly verify carry_out[0] equals carry_in when
    // x[0]=0 and y[0]=0 (no carry generation at LSB)
    //========================================================================

    // carry_in = 0, x[0]=0, y[0]=0 with various select combinations
    check_carry_out_lsb_equals_carry_in("lsb_cin0_00_sel00", 1'b0, 8'h00, 8'h00, 1'b0, 1'b0);
    check_carry_out_lsb_equals_carry_in("lsb_cin0_00_sel01", 1'b0, 8'h00, 8'h00, 1'b0, 1'b1);
    check_carry_out_lsb_equals_carry_in("lsb_cin0_00_sel10", 1'b0, 8'h00, 8'h00, 1'b1, 1'b0);
    check_carry_out_lsb_equals_carry_in("lsb_cin0_00_sel11", 1'b0, 8'h00, 8'h00, 1'b1, 1'b1);

    // carry_in = 1, x[0]=0, y[0]=0 with various select combinations
    check_carry_out_lsb_equals_carry_in("lsb_cin1_00_sel00", 1'b1, 8'h00, 8'h00, 1'b0, 1'b0);
    check_carry_out_lsb_equals_carry_in("lsb_cin1_00_sel01", 1'b1, 8'h00, 8'h00, 1'b0, 1'b1);
    check_carry_out_lsb_equals_carry_in("lsb_cin1_00_sel10", 1'b1, 8'h00, 8'h00, 1'b1, 1'b0);
    check_carry_out_lsb_equals_carry_in("lsb_cin1_00_sel11", 1'b1, 8'h00, 8'h00, 1'b1, 1'b1);

    // carry_in = 0, x[0]=0, y[0]=0 but upper bits non-zero
    check_carry_out_lsb_equals_carry_in("lsb_cin0_FE_FC_sel00", 1'b0, 8'hFE, 8'hFC, 1'b0, 1'b0);
    check_carry_out_lsb_equals_carry_in("lsb_cin1_FE_FC_sel11", 1'b1, 8'hFE, 8'hFC, 1'b1, 1'b1);

    // All tests passed
    $display("PASS: [REQ_CARRY_IN_INIT]");
    $finish;
  end

endmodule
