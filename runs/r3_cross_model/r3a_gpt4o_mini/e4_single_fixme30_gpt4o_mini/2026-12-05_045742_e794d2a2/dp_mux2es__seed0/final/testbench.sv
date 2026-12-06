module tb_dp_mux2es;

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
      $fatal(1, "FAIL: Output dout = %b, expected = %b", dout, expected);
    end
  endtask

  // Task to run tests for sel = 0
  task test_sel_low();
    // Test case 1: sel = 0, in0 = 4'b1010, in1 = 4'b0101
    in0 = 4'b1010; in1 = 4'b0101; sel = 1'b0;
    #1; // Wait for output to settle
    check_output(in0); // Expected output is in0

    // Test case 2: sel = 0, in0 = 4'b1111, in1 = 4'b0000
    in0 = 4'b1111; in1 = 4'b0000; sel = 1'b0;
    #1;
    check_output(in0); // Expected output is in0

    // Test case 3: sel = 0, in0 = 4'b1100, in1 = 4'b1100 (same data)
    in0 = 4'b1100; in1 = 4'b1100; sel = 1'b0;
    #1;
    check_output(in0); // Expected output is in0
  endtask

  // Task to run tests for sel = 1
  task test_sel_high();
    // Test case 1: sel = 1, in0 = 4'b1010, in1 = 4'b0101
    in0 = 4'b1010; in1 = 4'b0101; sel = 1'b1;
    #1;
    check_output(in1); // Expected output is in1

    // Test case 2: sel = 1, in0 = 4'b1111, in1 = 4'b0000
    in0 = 4'b1111; in1 = 4'b0000; sel = 1'b1;
    #1;
    check_output(in1); // Expected output is in1

    // Test case 3: sel = 1, in0 = 4'b1100, in1 = 4'b1100 (same data)
    in0 = 4'b1100; in1 = 4'b1100; sel = 1'b1;
    #1;
    check_output(in1); // Expected output is in1
  endtask

  // Task to run tests for default case
  task test_default_case();
    // Test case 1: sel = x, in0 = 4'b1010, in1 = 4'b0101 (unequal)
    in0 = 4'b1010; in1 = 4'b0101; sel = 1'bx;
    #1;
    check_output({SIZE{1'bx}}); // Expected output is indeterminate

    // Test case 2: sel = x, in0 = 4'b1100, in1 = 4'b1100 (equal)
    in0 = 4'b1100; in1 = 4'b1100; sel = 1'bx;
    #1;
    check_output(in0); // Expected output is in0 (equal case)

    // Test case 3: sel = z, in0 = 4'b1111, in1 = 4'b0000 (unequal)
    in0 = 4'b1111; in1 = 4'b0000; sel = 1'bz;
    #1;
    check_output({SIZE{1'bx}}); // Expected output is indeterminate

    // Test case 4: sel = z, in0 = 4'b1111, in1 = 4'b1111 (equal)
    in0 = 4'b1111; in1 = 4'b1111; sel = 1'bz;
    #1;
    check_output(in0); // Expected output is in0 (equal case)
  endtask

  // Initial block to run tests
  initial begin
    // Run tests for sel = 0
    test_sel_low();

    // Run tests for sel = 1
    test_sel_high();

    // Run tests for default cases
    test_default_case();

    // If all tests pass
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
