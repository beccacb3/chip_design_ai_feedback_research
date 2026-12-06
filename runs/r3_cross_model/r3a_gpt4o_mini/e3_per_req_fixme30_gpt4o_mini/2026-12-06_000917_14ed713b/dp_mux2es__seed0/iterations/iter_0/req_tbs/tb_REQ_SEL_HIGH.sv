module tb_REQ_SEL_HIGH;

  // Parameter for data width
  parameter SIZE = 8;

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
      $fatal(1, "FAIL: [REQ_SEL_HIGH] Output mismatch: expected %h, got %h", expected, dout);
    end
  endtask

  // Task to run tests for sel high
  task test_sel_high();
    // Test case 1: sel = 1, distinct data
    in0 = 8'hAA; // 10101010
    in1 = 8'h55; // 01010101
    sel = 1'b1;  // Select in1
    #1;          // Wait for output to settle
    check_output(in1); // Expect dout to be in1

    // Test case 2: sel = 1, same data
    in0 = 8'hFF; // 11111111
    in1 = 8'hFF; // 11111111
    sel = 1'b1;  // Select in1
    #1;          // Wait for output to settle
    check_output(in1); // Expect dout to be in1

    // Test case 3: sel = 1, different data
    in0 = 8'h00; // 00000000
    in1 = 8'h7F; // 01111111
    sel = 1'b1;  // Select in1
    #1;          // Wait for output to settle
    check_output(in1); // Expect dout to be in1
  endtask

  // Initial block to run tests
  initial begin
    // Run tests for sel high
    test_sel_high();

    // If all tests pass
    $display("PASS: [REQ_SEL_HIGH]");
    $finish;
  end

endmodule
