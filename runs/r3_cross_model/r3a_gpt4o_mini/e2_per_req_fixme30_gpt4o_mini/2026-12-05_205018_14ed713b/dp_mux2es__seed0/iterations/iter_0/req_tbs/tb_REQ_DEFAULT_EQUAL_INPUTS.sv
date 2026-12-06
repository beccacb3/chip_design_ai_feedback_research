module tb_REQ_DEFAULT_EQUAL_INPUTS;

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
            $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] Output mismatch. Expected: %b, Got: %b", expected, dout);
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
        $finish;
    end

endmodule
