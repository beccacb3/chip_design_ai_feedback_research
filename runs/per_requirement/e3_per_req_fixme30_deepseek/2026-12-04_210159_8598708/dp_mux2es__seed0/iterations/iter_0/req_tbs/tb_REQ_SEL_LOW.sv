`timescale 1ns/1ps

module tb_REQ_SEL_LOW;
    // Parameters
    localparam WIDTH = 8;
    
    // DUT signals
    logic [WIDTH-1:0] in0;
    logic [WIDTH-1:0] in1;
    logic sel;
    logic [WIDTH-1:0] dout;
    
    // Expected output
    logic [WIDTH-1:0] expected_dout;
    
    // DUT instantiation
    dp_mux2es #(.SIZE(WIDTH)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );
    
    // Task to check output
    task automatic check_output(input [WIDTH-1:0] expected, input string scenario);
        begin
            #1; // Small delay for combinational logic to settle
            if (dout !== expected) begin
                $fatal(1, "FAIL: [REQ_SEL_LOW] %s: Expected dout=0x%0h, got 0x%0h (in0=0x%0h, in1=0x%0h, sel=%b)", 
                       scenario, expected, dout, in0, in1, sel);
            end
        end
    endtask
    
    // Test stimulus
    initial begin
        // Initialize signals
        in0 = '0;
        in1 = '0;
        sel = 1'b0;
        
        // Wait for initialization
        #10;
        
        // Test 1: sel_low - Basic selection with sel=0
        $display("  Testing sel_low: basic selection");
        in0 = 8'hA5;
        in1 = 8'h5A;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low basic");
        
        // Test 2: sel_low_distinct_data - Different data values
        $display("  Testing sel_low_distinct_data: distinct data");
        in0 = 8'hFF;
        in1 = 8'h00;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_distinct_data");
        
        // Test 3: sel_low_distinct_data - Another distinct data pattern
        in0 = 8'h12;
        in1 = 8'h34;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_distinct_data pattern2");
        
        // Test 4: sel_low_same_data - Same data on both inputs
        $display("  Testing sel_low_same_data: same data");
        in0 = 8'hAB;
        in1 = 8'hAB;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_same_data");
        
        // Test 5: sel_low_same_data - All zeros
        in0 = 8'h00;
        in1 = 8'h00;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_same_data zeros");
        
        // Test 6: sel_low_same_data - All ones
        in0 = 8'hFF;
        in1 = 8'hFF;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low_same_data ones");
        
        // Test 7: sel_low - Boundary values
        $display("  Testing sel_low: boundary values");
        in0 = 8'h01;
        in1 = 8'hFE;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low boundary 1");
        
        in0 = 8'h80;
        in1 = 8'h7F;
        sel = 1'b0;
        expected_dout = in0;
        check_output(expected_dout, "sel_low boundary 2");
        
        // Test 8: sel_low - Random patterns
        $display("  Testing sel_low: random patterns");
        for (int i = 0; i < 10; i++) begin
            in0 = $urandom;
            in1 = $urandom;
            sel = 1'b0;
            expected_dout = in0;
            check_output(expected_dout, $sformatf("sel_low random %0d", i));
        end
        
        // Test 9: Verify sel=0 always selects in0 regardless of in1
        $display("  Testing sel_low: in0 selection independence");
        for (int i = 0; i < 5; i++) begin
            in0 = $urandom;
            in1 = ~in0; // Ensure different values
            sel = 1'b0;
            expected_dout = in0;
            check_output(expected_dout, $sformatf("sel_low independence %0d", i));
        end
        
        // Test 10: Verify output tracks in0 changes while sel=0
        $display("  Testing sel_low: output tracking");
        in0 = 8'h11;
        in1 = 8'h22;
        sel = 1'b0;
        #1;
        check_output(in0, "sel_low tracking initial");
        
        in0 = 8'h33;
        #1;
        check_output(in0, "sel_low tracking update1");
        
        in0 = 8'h44;
        #1;
        check_output(in0, "sel_low tracking update2");
        
        // Test 11: Verify output is stable when inputs don't change
        $display("  Testing sel_low: output stability");
        in0 = 8'h55;
        in1 = 8'h66;
        sel = 1'b0;
        #1;
        check_output(in0, "sel_low stability");
        #5;
        check_output(in0, "sel_low stability after delay");
        
        // All tests passed
        $display("PASS: [REQ_SEL_LOW]");
        $finish;
    end
    
    // Monitor for debugging (optional)
    initial begin
        $monitor("Time=%0t sel=%b in0=0x%0h in1=0x%0h dout=0x%0h", 
                 $time, sel, in0, in1, dout);
    end

endmodule
