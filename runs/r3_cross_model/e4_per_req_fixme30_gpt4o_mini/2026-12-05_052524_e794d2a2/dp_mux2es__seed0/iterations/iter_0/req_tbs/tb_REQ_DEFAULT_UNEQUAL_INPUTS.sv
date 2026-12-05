module tb_REQ_DEFAULT_UNEQUAL_INPUTS;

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
            $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Output mismatch: expected %b, got %b", expected, dout);
        end
    endtask

    // Test procedure
    initial begin
        // Test case 1: Default selection with unequal inputs
        in0 = 4'b0001; in1 = 4'b0010; sel = 1'bx; // sel is undefined
        #1; // Wait for a delta cycle
        check_output({SIZE{1'bx}}); // Expect all x's

        // Test case 2: Default selection with unequal inputs and sel as 'z'
        in0 = 4'b0001; in1 = 4'b0010; sel = 1'bz; // sel is high impedance
        #1; // Wait for a delta cycle
        check_output({SIZE{1'bx}}); // Expect all x's

        // Test case 3: Default selection with unequal inputs and sel as '0'
        in0 = 4'b0001; in1 = 4'b0010; sel = 1'b0; // sel is 0
        #1; // Wait for a delta cycle
        check_output(in0); // Expect in0 to be selected

        // Test case 4: Default selection with unequal inputs and sel as '1'
        in0 = 4'b0001; in1 = 4'b0010; sel = 1'b1; // sel is 1
        #1; // Wait for a delta cycle
        check_output(in1); // Expect in1 to be selected

        // Test case 5: Default selection with unequal inputs and sel as '1'b1
        in0 = 4'b0001; in1 = 4'b0001; sel = 1'bx; // sel is undefined, inputs are equal
        #1; // Wait for a delta cycle
        check_output(in0); // Expect in0 (or in1) to be selected

        // Test case 6: Default selection with equal inputs and sel as 'z'
        in0 = 4'b0001; in1 = 4'b0001; sel = 1'bz; // sel is high impedance
        #1; // Wait for a delta cycle
        check_output(in0); // Expect in0 (or in1) to be selected

        // If all checks pass
        $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
        $finish;
    end

endmodule
