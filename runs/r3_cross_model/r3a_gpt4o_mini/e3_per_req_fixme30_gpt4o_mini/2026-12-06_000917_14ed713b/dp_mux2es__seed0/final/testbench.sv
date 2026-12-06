`timescale 1ns/1ps

// ===== Requirement Group: REQ_SEL_HIGH =====
module tb_REQ_SEL_HIGH;
    reg __req_done = 1'b0;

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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] Output mismatch: expected %h, got %h", expected, dout); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_SEL_LOW =====
module tb_REQ_SEL_LOW;
    reg __req_done = 1'b0;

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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] Output mismatch: expected %b, got %b", expected, dout); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_DEFAULT_EQUAL_INPUTS =====
module tb_REQ_DEFAULT_EQUAL_INPUTS;
    reg __req_done = 1'b0;

    parameter SIZE = 4; // Parameterize the size of the inputs and output
    reg [SIZE-1:0] in0, in1; // Input signals
    reg sel; // Selection signal
    wire [SIZE-1:0] dout; // Output signal

    // Instantiate the DUT
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );

    // Task to check output against expected value
    task check_output(input [SIZE-1:0] expected);
        if (dout !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] Output mismatch. Expected: %b, Got: %b", expected, dout); end
        end
    endtask

    // Test scenarios
    initial begin
        // Test case 1: Default case with equal inputs and sel = 'x'
        in0 = 4'b1010; 
        in1 = 4'b1010; 
        sel = 1'bx; // Undefined state
        #1; // Wait for a delta cycle
        check_output(in0); // dout should be equal to in0 (and in1)

        // Test case 2: Default case with equal inputs and sel = 'z'
        in0 = 4'b1100; 
        in1 = 4'b1100; 
        sel = 1'bz; // High impedance state
        #1; // Wait for a delta cycle
        check_output(in0); // dout should be equal to in0 (and in1)

        // Test case 3: Default case with equal inputs and sel = '0'
        in0 = 4'b1111; 
        in1 = 4'b1111; 
        sel = 1'b0; // Select in0
        #1; // Wait for a delta cycle
        check_output(in0); // dout should be equal to in0

        // Test case 4: Default case with equal inputs and sel = '1'
        in0 = 4'b0000; 
        in1 = 4'b0000; 
        sel = 1'b1; // Select in1
        #1; // Wait for a delta cycle
        check_output(in1); // dout should be equal to in1

        // Test case 5: Default case with unequal inputs and sel = 'x'
        in0 = 4'b0011; 
        in1 = 4'b1100; 
        sel = 1'bx; // Undefined state
        #1; // Wait for a delta cycle
        check_output({SIZE{1'bx}}); // dout should be indeterminate

        // Test case 6: Default case with unequal inputs and sel = 'z'
        in0 = 4'b0101; 
        in1 = 4'b1010; 
        sel = 1'bz; // High impedance state
        #1; // Wait for a delta cycle
        check_output({SIZE{1'bx}}); // dout should be indeterminate

        // If all checks pass
        $display("PASS: [REQ_DEFAULT_EQUAL_INPUTS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DEFAULT_UNEQUAL_INPUTS =====
module tb_REQ_DEFAULT_UNEQUAL_INPUTS;
    reg __req_done = 1'b0;

  parameter SIZE = 4; // Parameterize the size of the inputs and output
  reg [SIZE-1:0] in0, in1; // Input signals
  reg sel; // Selection signal
  wire [SIZE-1:0] dout; // Output signal

  // Instantiate the DUT
  dp_mux2es #(.SIZE(SIZE)) dut (
    .dout(dout),
    .in0(in0),
    .in1(in1),
    .sel(sel)
  );

  // Task to check the output against expected value
  task check_output(input [SIZE-1:0] expected);
    if (dout !== expected) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Output mismatch. Expected: %b, Got: %b", expected, dout); end
    end
  endtask

  // Test procedure
  initial begin
    // Test case 1: sel is 'x' and in0 != in1
    in0 = 4'b1010; 
    in1 = 4'b0101; 
    sel = 1'bx; 
    #1; // Wait for a delta cycle
    check_output({SIZE{1'bx}}); // Expect all x's

    // Test case 2: sel is 'z' and in0 != in1
    in0 = 4'b1100; 
    in1 = 4'b0011; 
    sel = 1'bz; 
    #1; // Wait for a delta cycle
    check_output({SIZE{1'bx}}); // Expect all x's

    // Test case 3: sel is '0' and in0 != in1
    in0 = 4'b1111; 
    in1 = 4'b0000; 
    sel = 1'b0; 
    #1; // Wait for a delta cycle
    check_output(in0); // Expect in0 to be selected

    // Test case 4: sel is '1' and in0 != in1
    in0 = 4'b0001; 
    in1 = 4'b1110; 
    sel = 1'b1; 
    #1; // Wait for a delta cycle
    check_output(in1); // Expect in1 to be selected

    // Test case 5: sel is 'x' and in0 == in1
    in0 = 4'b1111; 
    in1 = 4'b1111; 
    sel = 1'bx; 
    #1; // Wait for a delta cycle
    check_output(in0); // Expect in0 (or in1) to be selected

    // Test case 6: sel is 'z' and in0 == in1
    in0 = 4'b1010; 
    in1 = 4'b1010; 
    sel = 1'bz; 
    #1; // Wait for a delta cycle
    check_output(in0); // Expect in0 (or in1) to be selected

    // If all checks pass
    $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module dp_mux2es_combined_tb;
    tb_REQ_SEL_HIGH u_REQ_SEL_HIGH();
    tb_REQ_SEL_LOW u_REQ_SEL_LOW();
    tb_REQ_DEFAULT_EQUAL_INPUTS u_REQ_DEFAULT_EQUAL_INPUTS();
    tb_REQ_DEFAULT_UNEQUAL_INPUTS u_REQ_DEFAULT_UNEQUAL_INPUTS();

    initial begin
        wait (u_REQ_SEL_HIGH.__req_done && u_REQ_SEL_LOW.__req_done && u_REQ_DEFAULT_EQUAL_INPUTS.__req_done && u_REQ_DEFAULT_UNEQUAL_INPUTS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
