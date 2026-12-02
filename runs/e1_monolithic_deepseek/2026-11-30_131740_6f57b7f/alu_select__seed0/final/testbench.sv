`timescale 1ns/1ps

module tb_alu_select;
    // Testbench signals
    reg ctl_alu_oe;
    reg ctl_alu_shift_oe;
    reg ctl_alu_op2_oe;
    reg ctl_alu_res_oe;
    reg ctl_alu_op1_oe;
    reg ctl_alu_bs_oe;
    reg ctl_alu_op1_sel_bus;
    reg ctl_alu_op1_sel_low;
    reg ctl_alu_op1_sel_zero;
    reg ctl_alu_op2_sel_zero;
    reg ctl_alu_op2_sel_bus;
    reg ctl_alu_op2_sel_lq;
    reg ctl_alu_sel_op2_neg;
    reg ctl_alu_sel_op2_high;
    reg ctl_alu_core_R;
    reg ctl_alu_core_V;
    reg ctl_alu_core_S;
    
    wire alu_oe;
    wire alu_shift_oe;
    wire alu_op2_oe;
    wire alu_res_oe;
    wire alu_op1_oe;
    wire alu_bs_oe;
    wire alu_op1_sel_bus;
    wire alu_op1_sel_low;
    wire alu_op1_sel_zero;
    wire alu_op2_sel_zero;
    wire alu_op2_sel_bus;
    wire alu_op2_sel_lq;
    wire alu_sel_op2_neg;
    wire alu_sel_op2_high;
    wire alu_core_R;
    wire alu_core_V;
    wire alu_core_S;
    
    // DUT instantiation
    alu_select dut (
        .ctl_alu_oe(ctl_alu_oe),
        .ctl_alu_shift_oe(ctl_alu_shift_oe),
        .ctl_alu_op2_oe(ctl_alu_op2_oe),
        .ctl_alu_res_oe(ctl_alu_res_oe),
        .ctl_alu_op1_oe(ctl_alu_op1_oe),
        .ctl_alu_bs_oe(ctl_alu_bs_oe),
        .ctl_alu_op1_sel_bus(ctl_alu_op1_sel_bus),
        .ctl_alu_op1_sel_low(ctl_alu_op1_sel_low),
        .ctl_alu_op1_sel_zero(ctl_alu_op1_sel_zero),
        .ctl_alu_op2_sel_zero(ctl_alu_op2_sel_zero),
        .ctl_alu_op2_sel_bus(ctl_alu_op2_sel_bus),
        .ctl_alu_op2_sel_lq(ctl_alu_op2_sel_lq),
        .ctl_alu_sel_op2_neg(ctl_alu_sel_op2_neg),
        .ctl_alu_sel_op2_high(ctl_alu_sel_op2_high),
        .ctl_alu_core_R(ctl_alu_core_R),
        .ctl_alu_core_V(ctl_alu_core_V),
        .ctl_alu_core_S(ctl_alu_core_S),
        .alu_oe(alu_oe),
        .alu_shift_oe(alu_shift_oe),
        .alu_op2_oe(alu_op2_oe),
        .alu_res_oe(alu_res_oe),
        .alu_op1_oe(alu_op1_oe),
        .alu_bs_oe(alu_bs_oe),
        .alu_op1_sel_bus(alu_op1_sel_bus),
        .alu_op1_sel_low(alu_op1_sel_low),
        .alu_op1_sel_zero(alu_op1_sel_zero),
        .alu_op2_sel_zero(alu_op2_sel_zero),
        .alu_op2_sel_bus(alu_op2_sel_bus),
        .alu_op2_sel_lq(alu_op2_sel_lq),
        .alu_sel_op2_neg(alu_sel_op2_neg),
        .alu_sel_op2_high(alu_sel_op2_high),
        .alu_core_R(alu_core_R),
        .alu_core_V(alu_core_V),
        .alu_core_S(alu_core_S)
    );
    
    // Task to check all outputs match inputs
    task check_outputs;
        input [16:0] expected;
        begin
            // Check each output against expected
            // Bit ordering: [16]=ctl_alu_oe, [15]=ctl_alu_shift_oe, ... [0]=ctl_alu_core_S
            if (alu_oe !== expected[16])
                $fatal(1, "FAIL: alu_oe mismatch. Expected %b, got %b", expected[16], alu_oe);
            if (alu_shift_oe !== expected[15])
                $fatal(1, "FAIL: alu_shift_oe mismatch. Expected %b, got %b", expected[15], alu_shift_oe);
            if (alu_op2_oe !== expected[14])
                $fatal(1, "FAIL: alu_op2_oe mismatch. Expected %b, got %b", expected[14], alu_op2_oe);
            if (alu_res_oe !== expected[13])
                $fatal(1, "FAIL: alu_res_oe mismatch. Expected %b, got %b", expected[13], alu_res_oe);
            if (alu_op1_oe !== expected[12])
                $fatal(1, "FAIL: alu_op1_oe mismatch. Expected %b, got %b", expected[12], alu_op1_oe);
            if (alu_bs_oe !== expected[11])
                $fatal(1, "FAIL: alu_bs_oe mismatch. Expected %b, got %b", expected[11], alu_bs_oe);
            if (alu_op1_sel_bus !== expected[10])
                $fatal(1, "FAIL: alu_op1_sel_bus mismatch. Expected %b, got %b", expected[10], alu_op1_sel_bus);
            if (alu_op1_sel_low !== expected[9])
                $fatal(1, "FAIL: alu_op1_sel_low mismatch. Expected %b, got %b", expected[9], alu_op1_sel_low);
            if (alu_op1_sel_zero !== expected[8])
                $fatal(1, "FAIL: alu_op1_sel_zero mismatch. Expected %b, got %b", expected[8], alu_op1_sel_zero);
            if (alu_op2_sel_zero !== expected[7])
                $fatal(1, "FAIL: alu_op2_sel_zero mismatch. Expected %b, got %b", expected[7], alu_op2_sel_zero);
            if (alu_op2_sel_bus !== expected[6])
                $fatal(1, "FAIL: alu_op2_sel_bus mismatch. Expected %b, got %b", expected[6], alu_op2_sel_bus);
            if (alu_op2_sel_lq !== expected[5])
                $fatal(1, "FAIL: alu_op2_sel_lq mismatch. Expected %b, got %b", expected[5], alu_op2_sel_lq);
            if (alu_sel_op2_neg !== expected[4])
                $fatal(1, "FAIL: alu_sel_op2_neg mismatch. Expected %b, got %b", expected[4], alu_sel_op2_neg);
            if (alu_sel_op2_high !== expected[3])
                $fatal(1, "FAIL: alu_sel_op2_high mismatch. Expected %b, got %b", expected[3], alu_sel_op2_high);
            if (alu_core_R !== expected[2])
                $fatal(1, "FAIL: alu_core_R mismatch. Expected %b, got %b", expected[2], alu_core_R);
            if (alu_core_V !== expected[1])
                $fatal(1, "FAIL: alu_core_V mismatch. Expected %b, got %b", expected[1], alu_core_V);
            if (alu_core_S !== expected[0])
                $fatal(1, "FAIL: alu_core_S mismatch. Expected %b, got %b", expected[0], alu_core_S);
        end
    endtask
    
    // Task to apply stimulus and check
    task apply_test;
        input [16:0] stimulus;
        begin
            // Apply stimulus
            {ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe, 
             ctl_alu_op1_oe, ctl_alu_bs_oe, ctl_alu_op1_sel_bus, 
             ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero, ctl_alu_op2_sel_zero,
             ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq, ctl_alu_sel_op2_neg,
             ctl_alu_sel_op2_high, ctl_alu_core_R, ctl_alu_core_V, 
             ctl_alu_core_S} = stimulus;
            
            // Wait for combinational logic to settle
            #1;
            
            // Check outputs
            check_outputs(stimulus);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs to 0
        ctl_alu_oe = 0;
        ctl_alu_shift_oe = 0;
        ctl_alu_op2_oe = 0;
        ctl_alu_res_oe = 0;
        ctl_alu_op1_oe = 0;
        ctl_alu_bs_oe = 0;
        ctl_alu_op1_sel_bus = 0;
        ctl_alu_op1_sel_low = 0;
        ctl_alu_op1_sel_zero = 0;
        ctl_alu_op2_sel_zero = 0;
        ctl_alu_op2_sel_bus = 0;
        ctl_alu_op2_sel_lq = 0;
        ctl_alu_sel_op2_neg = 0;
        ctl_alu_sel_op2_high = 0;
        ctl_alu_core_R = 0;
        ctl_alu_core_V = 0;
        ctl_alu_core_S = 0;
        
        #1;
        // Test all zeros
        check_outputs(17'b0);
        
        // Test all ones
        apply_test(17'h1FFFF);
        
        // Test individual bits set
        for (int i = 0; i < 17; i++) begin
            apply_test(17'b1 << i);
        end
        
        // Test random patterns
        apply_test(17'b10101010101010101);
        apply_test(17'b01010101010101010);
        apply_test(17'b11001100110011001);
        apply_test(17'b00110011001100110);
        
        // Test alternating patterns
        apply_test(17'b11110000111100001);
        apply_test(17'b00001111000011110);
        
        // Test specific corner cases
        // All output enables set
        apply_test(17'b00000000000111111);
        // All operand selects set
        apply_test(17'b00011111111000000);
        // All core signals set
        apply_test(17'b11100000000000000);
        
        // Test mixed patterns
        apply_test(17'b10000000000000001);
        apply_test(17'b01000000000000010);
        apply_test(17'b00100000000000100);
        apply_test(17'b00010000000001000);
        apply_test(17'b00001000000010000);
        apply_test(17'b00000100000100000);
        apply_test(17'b00000010001000000);
        apply_test(17'b00000001010000000);
        apply_test(17'b00000000100000000);
        
        // Test with all signals toggled
        apply_test(17'h0AAAA);
        apply_test(17'h15555);
        
        // Test with random-like patterns
        apply_test(17'h12345);
        apply_test(17'h0F0F0);
        apply_test(17'hF0F0F);
        apply_test(17'h3C3C3);
        apply_test(17'hC3C3C);
        
        // Test with all bits set except one
        for (int i = 0; i < 17; i++) begin
            apply_test(~(17'b1 << i) & 17'h1FFFF);
        end
        
        // Final test - all zeros again
        apply_test(17'b0);
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
endmodule
