`timescale 1ns / 1ps

module tb_dp_mux2es;

    // Testbench parameters
    parameter TEST_SIZE = 8;
    parameter CLK_PERIOD = 10;
    parameter NUM_RANDOM_TESTS = 100;

    // DUT instantiation
    reg  [TEST_SIZE-1:0] in0;
    reg  [TEST_SIZE-1:0] in1;
    reg                  sel;
    wire [TEST_SIZE-1:0] dout;

    dp_mux2es #(.SIZE(TEST_SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );

    // Test control signals
    integer test_num;
    integer seed;
    integer i;
    reg [TEST_SIZE-1:0] expected_dout;
    reg [TEST_SIZE-1:0] random_val0;
    reg [TEST_SIZE-1:0] random_val1;

    // Task to check output with detailed error message
    task automatic check_output(
        input [TEST_SIZE-1:0] expected,
        input [TEST_SIZE-1:0] actual,
        input string test_name
    );
        if (expected !== actual) begin
            $fatal(1, "FAIL: %s - Expected dout=0x%h, Got dout=0x%h (sel=%b, in0=0x%h, in1=0x%h)",
                   test_name, expected, actual, sel, in0, in1);
        end
    endtask

    // Task to apply inputs and check after delay
    task automatic apply_and_check(
        input [TEST_SIZE-1:0] in0_val,
        input [TEST_SIZE-1:0] in1_val,
        input                 sel_val,
        input string          test_name
    );
        in0 = in0_val;
        in1 = in1_val;
        sel = sel_val;
        #1; // Allow combinational logic to settle
        if (sel_val === 1'b0) begin
            expected_dout = in0_val;
        end else if (sel_val === 1'b1) begin
            expected_dout = in1_val;
        end else begin
            // For X or Z on sel, check default behavior
            if (in0_val === in1_val) begin
                expected_dout = in0_val;
            end else begin
                expected_dout = {TEST_SIZE{1'bx}};
            end
        end
        check_output(expected_dout, dout, test_name);
    endtask

    // Task to generate random value
    function automatic [TEST_SIZE-1:0] get_random;
        input integer seed_in;
        reg [31:0] rand_val;
        begin
            rand_val = $urandom(seed_in);
            get_random = rand_val[TEST_SIZE-1:0];
        end
    endfunction

    // Initial block for test execution
    initial begin
        $display("==============================================");
        $display("Starting dp_mux2es Testbench (SIZE=%0d)", TEST_SIZE);
        $display("==============================================");

        // Initialize inputs
        in0 = {TEST_SIZE{1'b0}};
        in1 = {TEST_SIZE{1'b0}};
        sel = 1'b0;
        seed = 42;
        test_num = 0;

        // Wait for initial stabilization
        #5;

        // =============================================
        // Test 1: Basic functionality - sel=0 selects in0
        // =============================================
        test_num = 1;
        $display("Test %0d: sel=0 selects in0", test_num);
        apply_and_check(8'hA5, 8'h5A, 1'b0, "sel=0 basic");
        apply_and_check(8'h00, 8'hFF, 1'b0, "sel=0 zeros vs ones");
        apply_and_check(8'hFF, 8'h00, 1'b0, "sel=0 ones vs zeros");

        // =============================================
        // Test 2: Basic functionality - sel=1 selects in1
        // =============================================
        test_num = 2;
        $display("Test %0d: sel=1 selects in1", test_num);
        apply_and_check(8'hA5, 8'h5A, 1'b1, "sel=1 basic");
        apply_and_check(8'h00, 8'hFF, 1'b1, "sel=1 zeros vs ones");
        apply_and_check(8'hFF, 8'h00, 1'b1, "sel=1 ones vs zeros");

        // =============================================
        // Test 3: All zeros pattern
        // =============================================
        test_num = 3;
        $display("Test %0d: All zeros", test_num);
        apply_and_check(8'h00, 8'h00, 1'b0, "all zeros sel=0");
        apply_and_check(8'h00, 8'h00, 1'b1, "all zeros sel=1");

        // =============================================
        // Test 4: All ones pattern
        // =============================================
        test_num = 4;
        $display("Test %0d: All ones", test_num);
        apply_and_check(8'hFF, 8'hFF, 1'b0, "all ones sel=0");
        apply_and_check(8'hFF, 8'hFF, 1'b1, "all ones sel=1");

        // =============================================
        // Test 5: Walking ones on in0 with sel=0
        // =============================================
        test_num = 5;
        $display("Test %0d: Walking ones on in0 (sel=0)", test_num);
        for (i = 0; i < TEST_SIZE; i = i + 1) begin
            in0 = 1 << i;
            in1 = ~in0;
            sel = 1'b0;
            #1;
            expected_dout = in0;
            check_output(expected_dout, dout, $sformatf("walking ones in0 bit %0d", i));
        end

        // =============================================
        // Test 6: Walking ones on in1 with sel=1
        // =============================================
        test_num = 6;
        $display("Test %0d: Walking ones on in1 (sel=1)", test_num);
        for (i = 0; i < TEST_SIZE; i = i + 1) begin
            in0 = ~(1 << i);
            in1 = 1 << i;
            sel = 1'b1;
            #1;
            expected_dout = in1;
            check_output(expected_dout, dout, $sformatf("walking ones in1 bit %0d", i));
        end

        // =============================================
        // Test 7: Walking zeros on in0 with sel=0
        // =============================================
        test_num = 7;
        $display("Test %0d: Walking zeros on in0 (sel=0)", test_num);
        for (i = 0; i < TEST_SIZE; i = i + 1) begin
            in0 = ~(1 << i);
            in1 = 1 << i;
            sel = 1'b0;
            #1;
            expected_dout = in0;
            check_output(expected_dout, dout, $sformatf("walking zeros in0 bit %0d", i));
        end

        // =============================================
        // Test 8: Walking zeros on in1 with sel=1
        // =============================================
        test_num = 8;
        $display("Test %0d: Walking zeros on in1 (sel=1)", test_num);
        for (i = 0; i < TEST_SIZE; i = i + 1) begin
            in0 = 1 << i;
            in1 = ~(1 << i);
            sel = 1'b1;
            #1;
            expected_dout = in1;
            check_output(expected_dout, dout, $sformatf("walking zeros in1 bit %0d", i));
        end

        // =============================================
        // Test 9: Alternating patterns (0xAA, 0x55)
        // =============================================
        test_num = 9;
        $display("Test %0d: Alternating patterns", test_num);
        apply_and_check(8'hAA, 8'h55, 1'b0, "AA vs 55 sel=0");
        apply_and_check(8'hAA, 8'h55, 1'b1, "AA vs 55 sel=1");
        apply_and_check(8'h55, 8'hAA, 1'b0, "55 vs AA sel=0");
        apply_and_check(8'h55, 8'hAA, 1'b1, "55 vs AA sel=1");

        // =============================================
        // Test 10: Same inputs, toggle sel
        // =============================================
        test_num = 10;
        $display("Test %0d: Same inputs, toggle sel", test_num);
        apply_and_check(8'h3C, 8'h3C, 1'b0, "same inputs sel=0");
        apply_and_check(8'h3C, 8'h3C, 1'b1, "same inputs sel=1");

        // =============================================
        // Test 11: Dynamic sel toggling
        // =============================================
        test_num = 11;
        $display("Test %0d: Dynamic sel toggling", test_num);
        in0 = 8'h12;
        in1 = 8'h34;
        sel = 1'b0;
        #1;
        expected_dout = in0;
        check_output(expected_dout, dout, "dynamic toggle initial sel=0");
        sel = 1'b1;
        #1;
        expected_dout = in1;
        check_output(expected_dout, dout, "dynamic toggle sel=1");
        sel = 1'b0;
        #1;
        expected_dout = in0;
        check_output(expected_dout, dout, "dynamic toggle back to sel=0");

        // =============================================
        // Test 12: Dynamic input changes while sel constant
        // =============================================
        test_num = 12;
        $display("Test %0d: Dynamic input changes", test_num);
        sel = 1'b0;
        in0 = 8'h01;
        in1 = 8'hFE;
        #1;
        expected_dout = in0;
        check_output(expected_dout, dout, "dynamic in0 change 1");
        in0 = 8'h02;
        #1;
        expected_dout = in0;
        check_output(expected_dout, dout, "dynamic in0 change 2");
        in0 = 8'h04;
        #1;
        expected_dout = in0;
        check_output(expected_dout, dout, "dynamic in0 change 3");

        sel = 1'b1;
        in1 = 8'h80;
        #1;
        expected_dout = in1;
        check_output(expected_dout, dout, "dynamic in1 change 1");
        in1 = 8'h40;
        #1;
        expected_dout = in1;
        check_output(expected_dout, dout, "dynamic in1 change 2");
        in1 = 8'h20;
        #1;
        expected_dout = in1;
        check_output(expected_dout, dout, "dynamic in1 change 3");

        // =============================================
        // Test 13: Corner case - sel = X (unknown)
        // =============================================
        test_num = 13;
        $display("Test %0d: sel = X (unknown) - default case", test_num);
        // When in0 != in1 and sel is X, output should be all X
        in0 = 8'hA5;
        in1 = 8'h5A;
        sel = 1'bx;
        #1;
        expected_dout = {TEST_SIZE{1'bx}};
        check_output(expected_dout, dout, "sel=X with different inputs");

        // When in0 == in1 and sel is X, output should be in0 (or in1)
        in0 = 8'h3C;
        in1 = 8'h3C;
        sel = 1'bx;
        #1;
        expected_dout = in0;
        check_output(expected_dout, dout, "sel=X with same inputs");

        // =============================================
        // Test 14: Corner case - sel = Z (high impedance)
        // =============================================
        test_num = 14;
        $display("Test %0d: sel = Z (high impedance) - default case", test_num);
        in0 = 8'hA5;
        in1 = 8'h5A;
        sel = 1'bz;
        #1;
        expected_dout = {TEST_SIZE{1'bx}};
        check_output(expected_dout, dout, "sel=Z with different inputs");

        in0 = 8'h3C;
        in1 = 8'h3C;
        sel = 1'bz;
        #1;
        expected_dout = in0;
        check_output(expected_dout, dout, "sel=Z with same inputs");

        // =============================================
        // Test 15: Corner case - inputs with X values
        // =============================================
        test_num = 15;
        $display("Test %0d: Inputs with X values", test_num);
        in0 = 8'hA5;
        in1 = {4'hF, 4'hx};
        sel = 1'b0;
        #1;
        expected_dout = in0;
        check_output(expected_dout, dout, "in1 has X, sel=0");

        in0 = {4'hx, 4'h5};
        in1 = 8'h5A;
        sel = 1'b1;
        #1;
        expected_dout = in1;
        check_output(expected_dout, dout, "in0 has X, sel=1");

        in0 = {4'hx, 4'h5};
        in1 = 8'h5A;
        sel = 1'b0;
        #1;
        expected_dout = in0;
        check_output(expected_dout, dout, "in0 has X, sel=0 selects in0 with X");

        // =============================================
        // Test 16: Random testing
        // =============================================
        test_num = 16;
        $display("Test %0d: Random testing (%0d iterations)", test_num, NUM_RANDOM_TESTS);
        for (i = 0; i < NUM_RANDOM_TESTS; i = i + 1) begin
            random_val0 = get_random(seed + i);
            random_val1 = get_random(seed + i + 1000);
            // Test with sel=0
            apply_and_check(random_val0, random_val1, 1'b0,
                          $sformatf("random test %0d sel=0", i));
            // Test with sel=1
            apply_and_check(random_val0, random_val1, 1'b1,
                          $sformatf("random test %0d sel=1", i));
        end

        // =============================================
        // Test 17: Maximum and minimum values
        // =============================================
        test_num = 17;
        $display("Test %0d: Maximum and minimum values", test_num);
        apply_and_check({TEST_SIZE{1'b1}}, {TEST_SIZE{1'b0}}, 1'b0, "max vs min sel=0");
        apply_and_check({TEST_SIZE{1'b1}}, {TEST_SIZE{1'b0}}, 1'b1, "max vs min sel=1");
        apply_and_check({TEST_SIZE{1'b0}}, {TEST_SIZE{1'b1}}, 1'b0, "min vs max sel=0");
        apply_and_check({TEST_SIZE{1'b0}}, {TEST_SIZE{1'b1}}, 1'b1, "min vs max sel=1");

        // =============================================
        // Test 18: Glitch test - rapid sel toggling
        // =============================================
        test_num = 18;
        $display("Test %0d: Rapid sel toggling", test_num);
        in0 = 8'h0F;
        in1 = 8'hF0;
        repeat(10) begin
            sel = 1'b0;
            #1;
            expected_dout = in0;
            check_output(expected_dout, dout, "rapid toggle sel=0");
            sel = 1'b1;
            #1;
            expected_dout = in1;
            check_output(expected_dout, dout, "rapid toggle sel=1");
        end

        // =============================================
        // All tests passed
        // =============================================
        $display("==============================================");
        $display("ALL TESTS PASSED");
        $display("==============================================");
        $finish;
    end

endmodule
