module tb_REQ_DEFAULT_EQUAL_INPUTS;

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
            $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] Output mismatch. Expected: %b, Got: %b", expected, dout);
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
        $finish;
    end

endmodule
