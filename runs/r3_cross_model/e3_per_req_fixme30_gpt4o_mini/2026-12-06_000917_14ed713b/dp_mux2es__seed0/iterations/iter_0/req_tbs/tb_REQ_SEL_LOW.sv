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
      $fatal(1, "FAIL: [REQ_SEL_LOW] Output mismatch: expected %b, got %b", expected, dout);
    end
  endtask

  // Test scenarios
  initial begin
    // Test case 1: sel is low, in0 should be selected
    in0 = 4'b1010; // Example data for in0
    in1 = 4'b0101; // Example data for in1
    sel = 1'b0;    // Select in0
    #1;            // Wait for a delta cycle
    check_output(in0); // Check if dout matches in0

    // Test case 2: sel is low, distinct data
    in0 = 4'b1111; // New data for in0
    in1 = 4'b0000; // New data for in1
    sel = 1'b0;    // Select in0
    #1;            // Wait for a delta cycle
    check_output(in0); // Check if dout matches in0

    // Test case 3: sel is low, same data
    in0 = 4'b1111; // Same data for both inputs
    in1 = 4'b1111; // Same data for both inputs
    sel = 1'b0;    // Select in0
    #1;            // Wait for a delta cycle
    check_output(in0); // Check if dout matches in0

    // If all tests pass
    $display("PASS: [REQ_SEL_LOW]");
    $finish;
  end

endmodule
