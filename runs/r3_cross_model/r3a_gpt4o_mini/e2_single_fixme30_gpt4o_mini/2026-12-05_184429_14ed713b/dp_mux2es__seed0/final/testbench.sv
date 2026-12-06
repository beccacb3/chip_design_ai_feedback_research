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
      $fatal(1, "FAIL: Output mismatch. Expected: %b, Got: %b", expected, dout);
    end
  endtask

  // Task to run tests for sel = 0
  task test_sel_low();
    // Test case: sel = 0, in0 = 4'b1010, in1 = 4'b0101
    in0 = 4'b1010; in1 = 4'b0101; sel = 1'b0;
    #1; // Wait for output to settle
    check_output(in0); // [REQ_SEL_LOW]

    // Test case: sel = 0, in0 = 4'b1111, in1 = 4'b0000
    in0 = 4'b1111; in1 = 4'b0000; sel = 1'b0;
    #1;
    check_output(in0); // [REQ_SEL_LOW]

    // Test case: sel = 0, in0 = in1 (4'b1100)
    in0 = 4'b1100; in1 = 4'b1100; sel = 1'b0;
    #1;
    check_output(in0); // [REQ_SEL_LOW]
  endtask

  // Task to run tests for sel = 1
  task test_sel_high();
    // Test case: sel = 1, in0 = 4'b1010, in1 = 4'b0101
    in0 = 4'b1010; in1 = 4'b0101; sel = 1'b1;
    #1;
    check_output(in1); // [REQ_SEL_HIGH]

    // Test case: sel = 1, in0 = 4'b1111, in1 = 4'b0000
    in0 = 4'b1111; in1 = 4'b0000; sel = 1'b1;
    #1;
    check_output(in1); // [REQ_SEL_HIGH]

    // Test case: sel = 1, in0 = in1 (4'b1100)
    in0 = 4'b1100; in1 = 4'b1100; sel = 1'b1;
    #1;
    check_output(in1); // [REQ_SEL_HIGH]
  endtask

  // Task to run tests for default case
  task test_default_case();
    // Test case: sel = x, in0 = 4'b1010, in1 = 4'b0101
    in0 = 4'b1010; in1 = 4'b0101; sel = 1'bx;
    #1;
    check_output({SIZE{1'bx}}); // [REQ_DEFAULT_UNEQUAL_INPUTS]

    // Test case: sel = x, in0 = in1 (4'b1100)
    in0 = 4'b1100; in1 = 4'b1100; sel = 1'bx;
    #1;
    check_output(in0); // [REQ_DEFAULT_EQUAL_INPUTS]

    // Test case: sel = z, in0 = 4'b1010, in1 = 4'b0101
    in0 = 4'b1010; in1 = 4'b0101; sel = 1'bz;
    #1;
    check_output({SIZE{1'bx}}); // [REQ_DEFAULT_UNEQUAL_INPUTS]

    // Test case: sel = z, in0 = in1 (4'b1100)
    in0 = 4'b1100; in1 = 4'b1100; sel = 1'bz;
    #1;
    check_output(in0); // [REQ_DEFAULT_EQUAL_INPUTS]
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
