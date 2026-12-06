module tb_REQ_SEL_LOW;

  // Parameter for data width
  parameter SIZE = 4;

  // DUT signals
  logic [SIZE-1:0] in0, in1, dout;
  logic sel;

  // Instantiate the DUT
  dp_mux2es #(.SIZE(SIZE)) dut (
    .dout(dout),
    .in0(in0),
    .in1(in1),
    .sel(sel)
  );

  // Task to check output against expected value
  task check_output(logic [SIZE-1:0] expected);
    if (dout !== expected) begin
      $fatal(1, "FAIL: [REQ_SEL_LOW] Output mismatch. Expected: %b, Got: %b", expected, dout);
    end
  endtask

  // Task to run tests for sel = 0
  task test_sel_low();
    // Test case 1: sel = 0, in0 = 4'b1010
    in0 = 4'b1010; in1 = 4'b0101; sel = 1'b0;
    #1; // Wait for output to settle
    check_output(in0); // Expected output is in0

    // Test case 2: sel = 0, in0 = 4'b1111, in1 = 4'b0000 (distinct data)
    in0 = 4'b1111; in1 = 4'b0000; sel = 1'b0;
    #1; // Wait for output to settle
    check_output(in0); // Expected output is in0

    // Test case 3: sel = 0, in0 = 4'b1100, in1 = 4'b1100 (same data)
    in0 = 4'b1100; in1 = 4'b1100; sel = 1'b0;
    #1; // Wait for output to settle
    check_output(in0); // Expected output is in0
  endtask

  // Initial block to run the tests
  initial begin
    // Run tests for sel = 0
    test_sel_low();

    // If all tests pass
    $display("PASS: [REQ_SEL_LOW]");
    $finish;
  end

endmodule
