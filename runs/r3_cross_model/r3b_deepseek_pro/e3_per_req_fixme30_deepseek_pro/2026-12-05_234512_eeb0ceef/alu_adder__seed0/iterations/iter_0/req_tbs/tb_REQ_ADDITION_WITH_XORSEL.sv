module tb_REQ_ADDITION_WITH_XORSEL;

  // Testbench parameters
  localparam ADDER_WIDTH = 8;
  localparam NUM_TESTS = 256; // Exhaustive for 8-bit

  // DUT signals
  logic [ADDER_WIDTH - 1 :0] x;
  logic [ADDER_WIDTH - 1 :0] y;
  logic                      carry_in;
  logic                      ORsel;
  logic                      XORsel;
  logic [ADDER_WIDTH - 1 :0] xor_result;
  logic [ADDER_WIDTH - 1 :0] or_result;
  logic [ADDER_WIDTH - 1 :0] and_result;
  logic [ADDER_WIDTH     :0] carry_out;
  logic [ADDER_WIDTH - 1 :0] z;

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

  // Expected value computation function
  function automatic logic [ADDER_WIDTH-1:0] compute_expected_z(
    input logic [ADDER_WIDTH-1:0] x_in,
    input logic [ADDER_WIDTH-1:0] y_in,
    input logic                   carry_in_in,
    input logic                   ORsel_in,
    input logic                   XORsel_in
  );
    logic [ADDER_WIDTH:0] carry_chain;
    logic [ADDER_WIDTH-1:0] xor_xy;
    logic [ADDER_WIDTH-1:0] and_xy;
    logic [ADDER_WIDTH-1:0] or_xy;
    logic [ADDER_WIDTH-1:0] result;
    integer i;

    xor_xy = x_in ^ y_in;
    and_xy = x_in & y_in;
    or_xy  = x_in | y_in;

    carry_chain[0] = carry_in_in;

    for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
      if (XORsel_in) begin
        result[i] = xor_xy[i] ^ carry_chain[i];
      end else begin
        result[i] = xor_xy[i];
      end

      // Compute next carry (same as DUT logic)
      if (ORsel_in) begin
        carry_chain[i+1] = and_xy[i] | (or_xy[i] & carry_chain[i]);
      end else begin
        carry_chain[i+1] = and_xy[i] | (xor_xy[i] & carry_chain[i]);
      end
    end

    return result;
  endfunction

  // Test task for a single combination
  task automatic test_single(
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val,
    input logic                   carry_in_val,
    input logic                   ORsel_val,
    input logic                   XORsel_val
  );
    logic [ADDER_WIDTH-1:0] expected_z;
    logic [ADDER_WIDTH-1:0] expected_xor;
    logic [ADDER_WIDTH-1:0] expected_or;
    logic [ADDER_WIDTH-1:0] expected_and;

    // Drive inputs
    x        = x_val;
    y        = y_val;
    carry_in = carry_in_val;
    ORsel    = ORsel_val;
    XORsel   = XORsel_val;

    // Wait for combinational logic to settle
    #10;

    // Compute expected values
    expected_z   = compute_expected_z(x_val, y_val, carry_in_val, ORsel_val, XORsel_val);
    expected_xor = x_val ^ y_val;
    expected_or  = x_val | y_val;
    expected_and = x_val & y_val;

    // Check xor_result
    if (xor_result !== expected_xor) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] xor_result mismatch: x=%0d, y=%0d, got=%0d, expected=%0d",
             x_val, y_val, xor_result, expected_xor);
    end

    // Check or_result
    if (or_result !== expected_or) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] or_result mismatch: x=%0d, y=%0d, got=%0d, expected=%0d",
             x_val, y_val, or_result, expected_or);
    end

    // Check and_result
    if (and_result !== expected_and) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] and_result mismatch: x=%0d, y=%0d, got=%0d, expected=%0d",
             x_val, y_val, and_result, expected_and);
    end

    // Check z output (focus of REQ_ADDITION_WITH_XORSEL)
    if (z !== expected_z) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] z mismatch: x=%0d, y=%0d, carry_in=%0b, ORsel=%0b, XORsel=%0b, got=%0d, expected=%0d",
             x_val, y_val, carry_in_val, ORsel_val, XORsel_val, z, expected_z);
    end
  endtask

  // Test scenario: XORsel disabled (XORsel = 0)
  task automatic test_xorsel_disabled();
    integer i, j;
    $display("Testing XORsel disabled (XORsel=0) with various ORsel and carry_in...");
    // Exhaustive test for small width, or corner cases
    for (i = 0; i < 256; i = i + 1) begin
      for (j = 0; j < 256; j = j + 1) begin
        // ORsel=0, carry_in=0
        test_single(i[ADDER_WIDTH-1:0], j[ADDER_WIDTH-1:0], 1'b0, 1'b0, 1'b0);
        // ORsel=0, carry_in=1
        test_single(i[ADDER_WIDTH-1:0], j[ADDER_WIDTH-1:0], 1'b1, 1'b0, 1'b0);
        // ORsel=1, carry_in=0
        test_single(i[ADDER_WIDTH-1:0], j[ADDER_WIDTH-1:0], 1'b0, 1'b1, 1'b0);
        // ORsel=1, carry_in=1
        test_single(i[ADDER_WIDTH-1:0], j[ADDER_WIDTH-1:0], 1'b1, 1'b1, 1'b0);
      end
    end
  endtask

  // Test scenario: XORsel enabled (XORsel = 1)
  task automatic test_xorsel_enabled();
    integer i, j;
    $display("Testing XORsel enabled (XORsel=1) with various ORsel and carry_in...");
    for (i = 0; i < 256; i = i + 1) begin
      for (j = 0; j < 256; j = j + 1) begin
        // ORsel=0, carry_in=0
        test_single(i[ADDER_WIDTH-1:0], j[ADDER_WIDTH-1:0], 1'b0, 1'b0, 1'b1);
        // ORsel=0, carry_in=1
        test_single(i[ADDER_WIDTH-1:0], j[ADDER_WIDTH-1:0], 1'b1, 1'b0, 1'b1);
        // ORsel=1, carry_in=0
        test_single(i[ADDER_WIDTH-1:0], j[ADDER_WIDTH-1:0], 1'b0, 1'b1, 1'b1);
        // ORsel=1, carry_in=1
        test_single(i[ADDER_WIDTH-1:0], j[ADDER_WIDTH-1:0], 1'b1, 1'b1, 1'b1);
      end
    end
  endtask

  // Test specific corner cases for carry propagation
  task automatic test_carry_corners();
    $display("Testing carry propagation corner cases...");

    // Corner case: all ones with carry_in=1, XORsel=1
    test_single(8'hFF, 8'hFF, 1'b1, 1'b0, 1'b1);
    test_single(8'hFF, 8'hFF, 1'b1, 1'b1, 1'b1);

    // Corner case: all zeros with carry_in=1, XORsel=1
    test_single(8'h00, 8'h00, 1'b1, 1'b0, 1'b1);
    test_single(8'h00, 8'h00, 1'b1, 1'b1, 1'b1);

    // Corner case: alternating bits
    test_single(8'hAA, 8'h55, 1'b0, 1'b0, 1'b1);
    test_single(8'hAA, 8'h55, 1'b1, 1'b0, 1'b1);
    test_single(8'hAA, 8'h55, 1'b0, 1'b1, 1'b1);
    test_single(8'hAA, 8'h55, 1'b1, 1'b1, 1'b1);

    // Corner case: single bit carry propagation
    test_single(8'h01, 8'h01, 1'b0, 1'b0, 1'b1);
    test_single(8'h01, 8'h01, 1'b1, 1'b0, 1'b1);
    test_single(8'h80, 8'h80, 1'b0, 1'b0, 1'b1);
    test_single(8'h80, 8'h80, 1'b1, 1'b0, 1'b1);
  endtask

  // Main test sequence
  initial begin
    $display("==============================================");
    $display("Starting REQ_ADDITION_WITH_XORSEL testbench");
    $display("==============================================");

    // Initialize inputs
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for initial stabilization
    #10;

    // Run all test scenarios
    test_xorsel_disabled();
    test_xorsel_enabled();
    test_carry_corners();

    // All tests passed
    $display("PASS: [REQ_ADDITION_WITH_XORSEL]");
    $finish;
  end

endmodule
