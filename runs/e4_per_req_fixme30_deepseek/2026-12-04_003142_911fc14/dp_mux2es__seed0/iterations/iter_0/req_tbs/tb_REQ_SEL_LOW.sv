`timescale 1ns/1ps

module tb_REQ_SEL_LOW;
    // Parameters
    localparam SIZE = 8;
    
    // DUT signals
    logic [SIZE-1:0] in0;
    logic [SIZE-1:0] in1;
    logic            sel;
    logic [SIZE-1:0] dout;
    
    // Expected value
    logic [SIZE-1:0] expected_dout;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task check_output(input string scenario);
        begin
            if (dout !== expected_dout) begin
                $fatal(1, "FAIL: [REQ_SEL_LOW] %s: dout = %h, expected = %h", scenario, dout, expected_dout);
            end
        end
    endtask
    
    // Task to apply stimulus and check
    task apply_and_check(input logic [SIZE-1:0] a, input logic [SIZE-1:0] b, input string scenario);
        begin
            in0 = a;
            in1 = b;
            sel = 1'b0;
            #1; // Allow combinational logic to settle
            expected_dout = a; // sel=0 selects in0
            check_output(scenario);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        in0 = '0;
        in1 = '0;
        sel = 1'b0;
        #1;
        
        // Scenario: sel_low - basic selection with sel=0
        // Test with simple values
        apply_and_check(8'hAA, 8'h55, "sel_low basic");
        
        // Scenario: sel_low_distinct_data - different data values
        apply_and_check(8'hFF, 8'h00, "sel_low distinct data 1");
        apply_and_check(8'h00, 8'hFF, "sel_low distinct data 2");
        apply_and_check(8'h12, 8'h34, "sel_low distinct data 3");
        apply_and_check(8'h80, 8'h7F, "sel_low distinct data 4");
        
        // Scenario: sel_low_same_data - identical data values
        apply_and_check(8'h55, 8'h55, "sel_low same data 1");
        apply_and_check(8'h00, 8'h00, "sel_low same data 2");
        apply_and_check(8'hFF, 8'hFF, "sel_low same data 3");
        
        // Additional edge cases
        // All zeros
        apply_and_check(8'h00, 8'h00, "sel_low all zeros");
        // All ones
        apply_and_check(8'hFF, 8'hFF, "sel_low all ones");
        // Alternating patterns
        apply_and_check(8'hAA, 8'h55, "sel_low alternating pattern");
        apply_and_check(8'h55, 8'hAA, "sel_low reverse alternating");
        
        // Test with random values
        for (int i = 0; i < 10; i++) begin
            logic [SIZE-1:0] rand_a;
            logic [SIZE-1:0] rand_b;
            rand_a = $urandom;
            rand_b = $urandom;
            apply_and_check(rand_a, rand_b, $sformatf("sel_low random test %0d", i));
        end
        
        // Verify sel remains low throughout all tests
        if (sel !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SEL_LOW] sel signal changed unexpectedly");
        end
        
        // All tests passed
        $display("PASS: [REQ_SEL_LOW]");
        $finish;
    end
    
    // Monitor for unexpected changes
    always @(dout) begin
        if (sel === 1'b0) begin
            if (dout !== in0) begin
                $fatal(1, "FAIL: [REQ_SEL_LOW] Output changed unexpectedly: dout = %h, in0 = %h", dout, in0);
            end
        end
    end

endmodule
