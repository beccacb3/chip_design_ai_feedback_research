`timescale 1ns/1ps

module tb_REQ_SEL_LOW;
    // DUT parameters
    parameter SIZE = 8;
    
    // DUT signals
    logic [SIZE-1:0] in0;
    logic [SIZE-1:0] in1;
    logic            sel;
    logic [SIZE-1:0] dout;
    
    // Expected output
    logic [SIZE-1:0] expected_dout;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task check_output(input [SIZE-1:0] expected, input string scenario);
        begin
            #1; // Small delay for combinational logic to settle
            if (dout !== expected) begin
                $fatal(1, "FAIL: [REQ_SEL_LOW] %s: Expected dout=0x%0h, got 0x%0h (in0=0x%0h, in1=0x%0h, sel=%b)", 
                       scenario, expected, dout, in0, in1, sel);
            end
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize inputs
        in0 = '0;
        in1 = '0;
        sel = 1'b0;
        
        // Test 1: sel_low - basic selection with sel=0
        // Both inputs same value
        in0 = 8'hA5;
        in1 = 8'hA5;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_same_data");
        
        // Test 2: sel_low_distinct_data - different input values
        in0 = 8'h3C;
        in1 = 8'hC3;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_distinct_data");
        
        // Test 3: sel_low - another distinct data pattern
        in0 = 8'hFF;
        in1 = 8'h00;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_distinct_data_2");
        
        // Test 4: sel_low - boundary values
        in0 = 8'h00;
        in1 = 8'hFF;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_boundary");
        
        // Test 5: sel_low - random pattern
        in0 = 8'h5A;
        in1 = 8'hA5;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_random");
        
        // Test 6: sel_low - verify sel=0 always selects in0 regardless of in1
        // Test with multiple different in1 values while sel=0
        in0 = 8'h12;
        in1 = 8'h34;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_verify_in0");
        
        in1 = 8'h56;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_verify_in0_2");
        
        in1 = 8'h78;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_verify_in0_3");
        
        // Test 7: sel_low - all zeros
        in0 = 8'h00;
        in1 = 8'h00;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_all_zeros");
        
        // Test 8: sel_low - all ones
        in0 = 8'hFF;
        in1 = 8'hFF;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_all_ones");
        
        // Test 9: sel_low - alternating pattern
        in0 = 8'hAA;
        in1 = 8'h55;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_alternating");
        
        // Test 10: sel_low - verify output changes with in0 changes
        in0 = 8'h01;
        in1 = 8'h80;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_in0_change_1");
        
        in0 = 8'h02;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_in0_change_2");
        
        in0 = 8'h04;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_in0_change_3");
        
        // Test 11: sel_low - verify output is stable when inputs change
        // while sel remains 0
        in0 = 8'h10;
        in1 = 8'h20;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_stable_1");
        
        in1 = 8'h30; // Change in1, should not affect output
        expected_dout = in0;
        check_output(expected_dout, "sel_low_stable_2");
        
        in1 = 8'h40; // Change in1 again
        expected_dout = in0;
        check_output(expected_dout, "sel_low_stable_3");
        
        // Test 12: sel_low - verify with different SIZE parameter
        // This test uses the default SIZE=8, but we can also test with
        // a smaller size if needed. For now, we've covered the main cases.
        
        // All tests passed
        $display("PASS: [REQ_SEL_LOW]");
        $finish;
    end
    
    // Monitor for debugging (optional)
    // initial begin
    //     $monitor("Time=%0t sel=%b in0=0x%0h in1=0x%0h dout=0x%0h", 
    //              $time, sel, in0, in1, dout);
    // end

endmodule
