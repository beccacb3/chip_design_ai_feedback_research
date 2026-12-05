`timescale 1ns/1ps

module tb_dp_mux2es;

    // Parameters
    parameter SIZE = 8;
    
    // DUT signals
    logic [SIZE-1:0] in0;
    logic [SIZE-1:0] in1;
    logic            sel;
    logic [SIZE-1:0] dout;
    
    // Expected output
    logic [SIZE-1:0] expected_dout;
    
    // Test control
    int error_count = 0;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task automatic check_output(input string test_name);
        if (dout !== expected_dout) begin
            $display("FAIL: %s - Expected: %h, Got: %h (sel=%b, in0=%h, in1=%h)", 
                     test_name, expected_dout, dout, sel, in0, in1);
            $fatal(1, "FAIL: %s", test_name);
        end
    endtask
    
    // Task to run a single test case
    task automatic run_test(input logic [SIZE-1:0] test_in0,
                            input logic [SIZE-1:0] test_in1,
                            input logic test_sel,
                            input string test_name);
        begin
            in0 = test_in0;
            in1 = test_in1;
            sel = test_sel;
            #1; // Allow combinational logic to settle
            
            // Compute expected output
            if (test_sel === 1'b0) begin
                expected_dout = test_in0;
            end else if (test_sel === 1'b1) begin
                expected_dout = test_in1;
            end else begin
                // X or Z case - check default behavior
                if (test_in0 === test_in1) begin
                    expected_dout = test_in0;
                end else begin
                    expected_dout = {SIZE{1'bx}};
                end
            end
            
            check_output(test_name);
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting dp_mux2es testbench (SIZE=%0d)", SIZE);
        
        // Test 1: Basic selection with sel=0
        run_test(8'hAA, 8'h55, 1'b0, "sel=0 basic");
        
        // Test 2: Basic selection with sel=1
        run_test(8'hAA, 8'h55, 1'b1, "sel=1 basic");
        
        // Test 3: All zeros
        run_test(8'h00, 8'h00, 1'b0, "all zeros sel=0");
        run_test(8'h00, 8'h00, 1'b1, "all zeros sel=1");
        
        // Test 4: All ones
        run_test(8'hFF, 8'hFF, 1'b0, "all ones sel=0");
        run_test(8'hFF, 8'hFF, 1'b1, "all ones sel=1");
        
        // Test 5: Alternating patterns
        run_test(8'h55, 8'hAA, 1'b0, "alternating sel=0");
        run_test(8'h55, 8'hAA, 1'b1, "alternating sel=1");
        
        // Test 6: Random patterns
        run_test(8'h3C, 8'hC3, 1'b0, "random pattern sel=0");
        run_test(8'h3C, 8'hC3, 1'b1, "random pattern sel=1");
        
        // Test 7: Same inputs with different sel
        run_test(8'h7E, 8'h7E, 1'b0, "same inputs sel=0");
        run_test(8'h7E, 8'h7E, 1'b1, "same inputs sel=1");
        
        // Test 8: Boundary values
        run_test(8'h01, 8'h80, 1'b0, "boundary values sel=0");
        run_test(8'h01, 8'h80, 1'b1, "boundary values sel=1");
        
        // Test 9: X and Z on sel (default case)
        // When sel is X and inputs are different, output should be X
        in0 = 8'hAA;
        in1 = 8'h55;
        sel = 1'bx;
        #1;
        expected_dout = {SIZE{1'bx}};
        check_output("sel=X with different inputs");
        
        // When sel is X and inputs are same, output should be that value
        in0 = 8'hAA;
        in1 = 8'hAA;
        sel = 1'bx;
        #1;
        expected_dout = 8'hAA;
        check_output("sel=X with same inputs");
        
        // When sel is Z and inputs are different, output should be X
        in0 = 8'hAA;
        in1 = 8'h55;
        sel = 1'bz;
        #1;
        expected_dout = {SIZE{1'bx}};
        check_output("sel=Z with different inputs");
        
        // When sel is Z and inputs are same, output should be that value
        in0 = 8'h55;
        in1 = 8'h55;
        sel = 1'bz;
        #1;
        expected_dout = 8'h55;
        check_output("sel=Z with same inputs");
        
        // Test 10: X and Z on data inputs
        // X on in0 with sel=0
        in0 = {SIZE{1'bx}};
        in1 = 8'h55;
        sel = 1'b0;
        #1;
        expected_dout = {SIZE{1'bx}};
        check_output("in0=X sel=0");
        
        // X on in1 with sel=1
        in0 = 8'hAA;
        in1 = {SIZE{1'bx}};
        sel = 1'b1;
        #1;
        expected_dout = {SIZE{1'bx}};
        check_output("in1=X sel=1");
        
        // Z on in0 with sel=0
        in0 = {SIZE{1'bz}};
        in1 = 8'h55;
        sel = 1'b0;
        #1;
        expected_dout = {SIZE{1'bz}};
        check_output("in0=Z sel=0");
        
        // Z on in1 with sel=1
        in0 = 8'hAA;
        in1 = {SIZE{1'bz}};
        sel = 1'b1;
        #1;
        expected_dout = {SIZE{1'bz}};
        check_output("in1=Z sel=1");
        
        // Test 11: Rapid switching of sel
        in0 = 8'h0F;
        in1 = 8'hF0;
        sel = 1'b0;
        #1;
        expected_dout = 8'h0F;
        check_output("rapid switch initial");
        
        sel = 1'b1;
        #1;
        expected_dout = 8'hF0;
        check_output("rapid switch to sel=1");
        
        sel = 1'b0;
        #1;
        expected_dout = 8'h0F;
        check_output("rapid switch back to sel=0");
        
        // Test 12: Multiple SIZE configurations
        // Test with SIZE=1
        begin
            logic [0:0] small_in0, small_in1, small_dout;
            logic small_sel;
            
            dp_mux2es #(.SIZE(1)) small_dut (
                .dout(small_dout),
                .in0(small_in0),
                .in1(small_in1),
                .sel(small_sel)
            );
            
            // Test 1-bit mux
            small_in0 = 1'b0;
            small_in1 = 1'b1;
            small_sel = 1'b0;
            #1;
            if (small_dout !== 1'b0) begin
                $fatal(1, "FAIL: SIZE=1 sel=0");
            end
            
            small_sel = 1'b1;
            #1;
            if (small_dout !== 1'b1) begin
                $fatal(1, "FAIL: SIZE=1 sel=1");
            end
            
            // Test with X on sel
            small_sel = 1'bx;
            #1;
            if (small_dout !== 1'bx) begin
                $fatal(1, "FAIL: SIZE=1 sel=X with different inputs");
            end
            
            small_in0 = 1'b1;
            small_in1 = 1'b1;
            small_sel = 1'bx;
            #1;
            if (small_dout !== 1'b1) begin
                $fatal(1, "FAIL: SIZE=1 sel=X with same inputs");
            end
        end
        
        // Test 13: Test with SIZE=16
        begin
            logic [15:0] wide_in0, wide_in1, wide_dout;
            logic wide_sel;
            
            dp_mux2es #(.SIZE(16)) wide_dut (
                .dout(wide_dout),
                .in0(wide_in0),
                .in1(wide_in1),
                .sel(wide_sel)
            );
            
            wide_in0 = 16'hAAAA;
            wide_in1 = 16'h5555;
            wide_sel = 1'b0;
            #1;
            if (wide_dout !== 16'hAAAA) begin
                $fatal(1, "FAIL: SIZE=16 sel=0");
            end
            
            wide_sel = 1'b1;
            #1;
            if (wide_dout !== 16'h5555) begin
                $fatal(1, "FAIL: SIZE=16 sel=1");
            end
            
            // Test with X on sel
            wide_sel = 1'bx;
            #1;
            if (wide_dout !== {16{1'bx}}) begin
                $fatal(1, "FAIL: SIZE=16 sel=X with different inputs");
            end
        end
        
        // Test 14: Combinational behavior - no state retention
        // Change inputs without changing sel
        in0 = 8'h11;
        in1 = 8'h22;
        sel = 1'b0;
        #1;
        expected_dout = 8'h11;
        check_output("combinational check 1");
        
        in0 = 8'h33;
        #1;
        expected_dout = 8'h33;
        check_output("combinational check 2 (in0 change)");
        
        in1 = 8'h44;
        #1;
        expected_dout = 8'h33;
        check_output("combinational check 3 (in1 change with sel=0)");
        
        sel = 1'b1;
        #1;
        expected_dout = 8'h44;
        check_output("combinational check 4 (sel change)");
        
        // Test 15: All possible 2-bit patterns for small size
        begin
            logic [1:0] p_in0, p_in1, p_dout;
            logic p_sel;
            
            dp_mux2es #(.SIZE(2)) pattern_dut (
                .dout(p_dout),
                .in0(p_in0),
                .in1(p_in1),
                .sel(p_sel)
            );
            
            for (int i = 0; i < 4; i++) begin
                for (int j = 0; j < 4; j++) begin
                    p_in0 = i[1:0];
                    p_in1 = j[1:0];
                    p_sel = 1'b0;
                    #1;
                    if (p_dout !== p_in0) begin
                        $fatal(1, "FAIL: SIZE=2 pattern sel=0 in0=%0d in1=%0d", i, j);
                    end
                    
                    p_sel = 1'b1;
                    #1;
                    if (p_dout !== p_in1) begin
                        $fatal(1, "FAIL: SIZE=2 pattern sel=1 in0=%0d in1=%0d", i, j);
                    end
                end
            end
        end
        
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
