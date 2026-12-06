module tb_REQ_ADDITION_WITH_XORSEL;

  // Testbench parameters
  localparam ADDER_WIDTH = 8;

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
    #5;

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
  // When XORsel=0, z should equal x ^ y regardless of carry_in and ORsel
  task automatic test_xorsel_disabled();
    logic [ADDER_WIDTH-1:0] test_vectors [0:7];
    integer i, j, k, m;

    $display("Testing XORsel disabled (XORsel=0) with various ORsel and carry_in...");

    // Representative test vectors covering boundary and typical values
    test_vectors[0] = 8'h00;
    test_vectors[1] = 8'h01;
    test_vectors[2] = 8'h55;
    test_vectors[3] = 8'hAA;
    test_vectors[4] = 8'h7F;
    test_vectors[5] = 8'h80;
    test_vectors[6] = 8'hFE;
    test_vectors[7] = 8'hFF;

    for (i = 0; i < 8; i = i + 1) begin
      for (j = 0; j < 8; j = j + 1) begin
        for (k = 0; k < 2; k = k + 1) begin
          for (m = 0; m < 2; m = m + 1) begin
            test_single(test_vectors[i], test_vectors[j], 1'(k), 1'(m), 1'b0);
          end
        end
      end
    end
  endtask

  // Test scenario: XORsel enabled (XORsel = 1)
  // Carry propagates into sum; test carry chain thoroughly
  task automatic test_xorsel_enabled();
    logic [ADDER_WIDTH-1:0] x_vals [0:11];
    logic [ADDER_WIDTH-1:0] y_vals [0:11];
    integer i, j, k, m;

    $display("Testing XORsel enabled (XORsel=1) with various ORsel and carry_in...");

    // Vectors designed to exercise carry propagation across all bit positions
    x_vals[0]  = 8'h00;  y_vals[0]  = 8'h00;
    x_vals[1]  = 8'hFF;  y_vals[1]  = 8'hFF;
    x_vals[2]  = 8'hFF;  y_vals[2]  = 8'h01;
    x_vals[3]  = 8'h01;  y_vals[3]  = 8'hFF;
    x_vals[4]  = 8'hAA;  y_vals[4]  = 8'h55;
    x_vals[5]  = 8'h55;  y_vals[5]  = 8'hAA;
    x_vals[6]  = 8'h7F;  y_vals[6]  = 8'h01;
    x_vals[7]  = 8'h80;  y_vals[7]  = 8'h80;
    x_vals[8]  = 8'h01;  y_vals[8]  = 8'h01;
    x_vals[9]  = 8'hFE;  y_vals[9]  = 8'h01;
    x_vals[10] = 8'h0F;  y_vals[10] = 8'hF0;
    x_vals[11] = 8'hF0;  y_vals[11] = 8'h0F;

    for (i = 0; i < 12; i = i + 1) begin
      for (k = 0; k < 2; k = k + 1) begin
        for (m = 0; m < 2; m = m + 1) begin
          test_single(x_vals[i], y_vals[i], 1'(k), 1'(m), 1'b1);
        end
      end
    end
  endtask

  // Test specific corner cases for carry propagation with XORsel enabled
  task automatic test_xorsel_enabled_with_carry();
    $display("Testing XORsel enabled with carry_in=1 corner cases...");

    // Walking-ones: test carry ripple through each bit position
    test_single(8'h01, 8'h01, 1'b1, 1'b0, 1'b1);
    test_single(8'h02, 8'h02, 1'b1, 1'b0, 1'b1);
    test_single(8'h04, 8'h04, 1'b1, 1'b0, 1'b1);
    test_single(8'h08, 8'h08, 1'b1, 1'b0, 1'b1);
    test_single(8'h10, 8'h10, 1'b1, 1'b0, 1'b1);
    test_single(8'h20, 8'h20, 1'b1, 1'b0, 1'b1);
    test_single(8'h40, 8'h40, 1'b1, 1'b0, 1'b1);
    test_single(8'h80, 8'h80, 1'b1, 1'b0, 1'b1);

    // Walking-ones with ORsel=1
    test_single(8'h01, 8'h01, 1'b1, 1'b1, 1'b1);
    test_single(8'h02, 8'h02, 1'b1, 1'b1, 1'b1);
    test_single(8'h04, 8'h04, 1'b1, 1'b1, 1'b1);
    test_single(8'h08, 8'h08, 1'b1, 1'b1, 1'b1);
    test_single(8'h10, 8'h10, 1'b1, 1'b1, 1'b1);
    test_single(8'h20, 8'h20, 1'b1, 1'b1, 1'b1);
    test_single(8'h40, 8'h40, 1'b1, 1'b1, 1'b1);
    test_single(8'h80, 8'h80, 1'b1, 1'b1, 1'b1);

    // All-ones with carry_in=1
    test_single(8'hFF, 8'hFF, 1'b1, 1'b0, 1'b1);
    test_single(8'hFF, 8'hFF, 1'b1, 1'b1, 1'b1);

    // All-zeros with carry_in=1
    test_single(8'h00, 8'h00, 1'b1, 1'b0, 1'b1);
    test_single(8'h00, 8'h00, 1'b1, 1'b1, 1'b1);

    // Alternating bits with carry_in=1
    test_single(8'hAA, 8'h55, 1'b1, 1'b0, 1'b1);
    test_single(8'hAA, 8'h55, 1'b1, 1'b1, 1'b1);
    test_single(8'h55, 8'hAA, 1'b1, 1'b0, 1'b1);
    test_single(8'h55, 8'hAA, 1'b1, 1'b1, 1'b1);

    // MSB carry-out scenarios
    test_single(8'h80, 8'h80, 1'b0, 1'b0, 1'b1);
    test_single(8'h80, 8'h80, 1'b1, 1'b0, 1'b1);
    test_single(8'h80, 8'h80, 1'b0, 1'b1, 1'b1);
    test_single(8'h80, 8'h80, 1'b1, 1'b1, 1'b1);

    // Near-overflow scenarios
    test_single(8'h7F, 8'h01, 1'b0, 1'b0, 1'b1);
    test_single(8'h7F, 8'h01, 1'b1, 1'b0, 1'b1);
    test_single(8'h7F, 8'h01, 1'b0, 1'b1, 1'b1);
    test_single(8'h7F, 8'h01, 1'b1, 1'b1, 1'b1);
  endtask

  // Test scenario: XORsel disabled with carry_in=1
  // Verifies carry_in is ignored when XORsel=0
  task automatic test_xorsel_disabled_with_carry();
    logic [ADDER_WIDTH-1:0] test_vectors [0:7];
    integer i, j;

    $display("Testing XORsel disabled with carry_in=1 (carry should be ignored)...");

    test_vectors[0] = 8'h00;
    test_vectors[1] = 8'h01;
    test_vectors[2] = 8'h55;
    test_vectors[3] = 8'hAA;
    test_vectors[4] = 8'h7F;
    test_vectors[5] = 8'h80;
    test_vectors[6] = 8'hFE;
    test_vectors[7] = 8'hFF;

    for (i = 0; i < 8; i = i + 1) begin
      for (j = 0; j < 8; j = j + 1) begin
        // ORsel=0, carry_in=1, XORsel=0
        test_single(test_vectors[i], test_vectors[j], 1'b1, 1'b0, 1'b0);
        // ORsel=1, carry_in=1, XORsel=0
        test_single(test_vectors[i], test_vectors[j], 1'b1, 1'b1, 1'b0);
      end
    end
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
    #5;

    // Run all test scenarios
    test_xorsel_disabled();
    test_xorsel_disabled_with_carry();
    test_xorsel_enabled();
    test_xorsel_enabled_with_carry();

    // All tests passed
    $display("PASS: [REQ_ADDITION_WITH_XORSEL]");
    $finish;
  end

endmodule
