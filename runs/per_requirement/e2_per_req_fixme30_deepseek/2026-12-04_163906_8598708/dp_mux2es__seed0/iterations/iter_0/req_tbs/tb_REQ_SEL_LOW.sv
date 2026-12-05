module tb_REQ_SEL_LOW;
    // DUT parameters
    parameter SIZE = 8;
    
    // DUT signals
    logic [SIZE-1:0] in0, in1, dout;
    logic sel;
    
    // Testbench control
    int test_count = 0;
    
    // Instantiate DUT
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task check_output(input [SIZE-1:0] expected, input string scenario);
        begin
            test_count++;
            #1; // Allow combinational logic to settle
            if (dout !== expected) begin
                $fatal(1, "FAIL: [REQ_SEL_LOW] %s: Expected %0h, got %0h", scenario, expected, dout);
            end
        end
    endtask
    
    // Task to run a test scenario
    task run_test(input [SIZE-1:0] a, input [SIZE-1:0] b, input string scenario);
        begin
            in0 = a;
            in1 = b;
            sel = 1'b0;
            #1; // Apply stimulus
            check_output(a, scenario);
        end
    endtask
    
    initial begin
        // Test 1: sel_low - basic selection with distinct data
        run_test(8'hA5, 8'h5A, "sel_low_distinct_data");
        
        // Test 2: sel_low - same data on both inputs
        run_test(8'h3C, 8'h3C, "sel_low_same_data");
        
        // Test 3: sel_low - boundary values
        run_test(8'h00, 8'hFF, "sel_low_zero");
        run_test(8'hFF, 8'h00, "sel_low_max");
        
        // Test 4: sel_low - random patterns
        run_test(8'h12, 8'h34, "sel_low_pattern1");
        run_test(8'hAB, 8'hCD, "sel_low_pattern2");
        
        // Test 5: sel_low - verify in1 doesn't affect output
        in0 = 8'h55;
        in1 = 8'hAA;
        sel = 1'b0;
        #1;
        check_output(8'h55, "sel_low_in1_ignored");
        
        // Test 6: sel_low - verify output remains stable
        in0 = 8'h77;
        in1 = 8'h88;
        sel = 1'b0;
        #1;
        check_output(8'h77, "sel_low_stable1");
        #5;
        check_output(8'h77, "sel_low_stable2");
        
        // Test 7: sel_low - all zeros
        run_test(8'h00, 8'h00, "sel_low_all_zero");
        
        // Test 8: sel_low - all ones
        run_test(8'hFF, 8'hFF, "sel_low_all_one");
        
        // Test 9: sel_low - alternating patterns
        run_test(8'hAA, 8'h55, "sel_low_alternating1");
        run_test(8'h55, 8'hAA, "sel_low_alternating2");
        
        // Test 10: sel_low - verify with different data widths
        // (using same SIZE parameter, but testing various values)
        run_test(8'h01, 8'h10, "sel_low_bit0");
        run_test(8'h80, 8'h08, "sel_low_bit7");
        
        // All tests passed
        $display("PASS: [REQ_SEL_LOW]");
        $finish;
    end
    
endmodule
