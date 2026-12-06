module tb_dp_mux2es;

    // Parameter for data width
    parameter SIZE = 4; // Change this value to test different sizes

    // DUT signals
    logic [SIZE-1:0] in0, in1;
    logic [SIZE-1:0] dout;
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

    // Task to run a single test case
    task run_test(logic [SIZE-1:0] test_in0, logic [SIZE-1:0] test_in1, logic test_sel, logic [SIZE-1:0] expected_out);
        in0 = test_in0;
        in1 = test_in1;
        sel = test_sel;
        #1; // Wait for a delta cycle to allow DUT to settle
        check_output(expected_out);
    endtask

    // Initial block for test cases
    initial begin
        // Test case 1: sel = 0, expect dout = in0
        run_test(4'b0001, 4'b0010, 1'b0, 4'b0001);

        // Test case 2: sel = 1, expect dout = in1
        run_test(4'b0001, 4'b0010, 1'b1, 4'b0010);

        // Test case 3: Test with all bits set to 1
        run_test(4'b1111, 4'b0000, 1'b0, 4'b1111);
        run_test(4'b1111, 4'b0000, 1'b1, 4'b0000);

        // Test case 4: Test with all bits set to 0
        run_test(4'b0000, 4'b0000, 1'b0, 4'b0000);
        run_test(4'b0000, 4'b0000, 1'b1, 4'b0000);

        // Test case 5: Random values
        run_test(4'b1010, 4'b0101, 1'b0, 4'b1010);
        run_test(4'b1010, 4'b0101, 1'b1, 4'b0101);

        // Test case 6: Edge case with maximum values
        run_test(4'b1111, 4'b1111, 1'b0, 4'b1111);
        run_test(4'b1111, 4'b1111, 1'b1, 4'b1111);

        // If all tests pass
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
