`timescale 1ns/1ps

// ===== Requirement Group: REQ_SEL_HIGH =====
module tb_REQ_SEL_HIGH;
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] Output mismatch. Expected: %b, Got: %b", expected, dout); end
    end
  endtask

  // Task to run tests for sel high
  task test_sel_high();
    // Test case 1: sel = 1, distinct data
    in0 = 4'b1010; 
    in1 = 4'b0101; 
    sel = 1'b1; 
    #1; // Wait for output to settle
    check_output(in1); // Expect dout to be in1

    // Test case 2: sel = 1, same data
    in0 = 4'b1111; 
    in1 = 4'b1111; 
    sel = 1'b1; 
    #1; // Wait for output to settle
    check_output(in1); // Expect dout to be in1

    // Test case 3: sel = 1, different data
    in0 = 4'b0000; 
    in1 = 4'b1111; 
    sel = 1'b1; 
    #1; // Wait for output to settle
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

  // Task to run tests for sel = 0
  task test_sel_low();
    // Test case 1: sel = 0, distinct data
    in0 = 4'b1010; 
    in1 = 4'b0101; 
    sel = 1'b0; 
    #1; // Wait for a delta cycle
    check_output(in0); // Expect dout to be in0

    // Test case 2: sel = 0, same data
    in0 = 4'b1111; 
    in1 = 4'b1111; 
    sel = 1'b0; 
    #1; // Wait for a delta cycle
    check_output(in0); // Expect dout to be in0

    // Test case 3: sel = 0, different data
    in0 = 4'b0000; 
    in1 = 4'b1111; 
    sel = 1'b0; 
    #1; // Wait for a delta cycle
    check_output(in0); // Expect dout to be in0
  endtask

  // Initial block to run the tests
  initial begin
    // Run tests for sel = 0
    test_sel_low();

    // If all tests pass
    $display("PASS: [REQ_SEL_LOW]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_DEFAULT_EQUAL_INPUTS =====
module tb_REQ_DEFAULT_EQUAL_INPUTS;
    reg __req_done = 1'b0;

    parameter SIZE = 8; // Parameterize the size of the inputs and output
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

    initial begin
        // Test case 1: Default case with equal inputs and sel = 'x'
        in0 = 8'b10101010;
        in1 = 8'b10101010;
        sel = 1'bx; // Undefined state
        #1; // Wait for a delta cycle
        check_output(in0); // dout should be equal to in0 (and in1)

        // Test case 2: Default case with equal inputs and sel = 'z'
        in0 = 8'b11001100;
        in1 = 8'b11001100;
        sel = 1'bz; // High impedance state
        #1; // Wait for a delta cycle
        check_output(in0); // dout should be equal to in0 (and in1)

        // Test case 3: Default case with equal inputs and sel = '0'
        in0 = 8'b11110000;
        in1 = 8'b11110000;
        sel = 1'b0; // Select in0
        #1; // Wait for a delta cycle
        check_output(in0); // dout should be equal to in0

        // Test case 4: Default case with equal inputs and sel = '1'
        in0 = 8'b00001111;
        in1 = 8'b00001111;
        sel = 1'b1; // Select in1
        #1; // Wait for a delta cycle
        check_output(in1); // dout should be equal to in1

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Output mismatch: expected %b, got %b", expected, dout); end
        end
    endtask

    // Test procedure
    initial begin
        // Test case 1: Default selection with unequal inputs
        in0 = 4'b0001; in1 = 4'b0010; sel = 1'bx; // sel is undefined
        #1; // Wait for a delta cycle
        check_output({SIZE{1'bx}}); // Expect all x's

        // Test case 2: Default selection with unequal inputs
        in0 = 4'b0001; in1 = 4'b0010; sel = 1'bz; // sel is high impedance
        #1; // Wait for a delta cycle
        check_output({SIZE{1'bx}}); // Expect all x's

        // Test case 3: Default selection with unequal inputs
        in0 = 4'b0001; in1 = 4'b0010; sel = 1'b1; // sel is valid
        #1; // Wait for a delta cycle
        check_output(in1); // Expect in1 to be selected

        // Test case 4: Default selection with unequal inputs
        in0 = 4'b0001; in1 = 4'b0001; sel = 1'bx; // sel is undefined, inputs are equal
        #1; // Wait for a delta cycle
        check_output(in0); // Expect in0 (or in1) to be selected

        // Test case 5: Default selection with unequal inputs
        in0 = 4'b0001; in1 = 4'b0001; sel = 1'bz; // sel is high impedance, inputs are equal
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
