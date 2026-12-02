`timescale 1ns/1ps

module tb_alu_select;

    // DUT signals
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
    
    // Task to apply stimulus and check all outputs
    task check_all;
        input [16:0] stimulus;  // 17 input bits
        input [16:0] expected;   // 17 output bits
        input [31:0] test_id;
        begin
            // Apply stimulus
            {ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe, 
             ctl_alu_op1_oe, ctl_alu_bs_oe, ctl_alu_op1_sel_bus, 
             ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero, ctl_alu_op2_sel_zero,
             ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq, ctl_alu_sel_op2_neg,
             ctl_alu_sel_op2_high, ctl_alu_core_R, ctl_alu_core_V, 
             ctl_alu_core_S} = stimulus;
            
            #1; // Allow combinational logic to settle
            
            // Check all outputs
            if ({alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe, 
                 alu_op1_oe, alu_bs_oe, alu_op1_sel_bus, 
                 alu_op1_sel_low, alu_op1_sel_zero, alu_op2_sel_zero,
                 alu_op2_sel_bus, alu_op2_sel_lq, alu_sel_op2_neg,
                 alu_sel_op2_high, alu_core_R, alu_core_V, 
                 alu_core_S} !== expected) begin
                $fatal(1, "FAIL: Test %0d - Output mismatch. Expected %b, got %b", 
                       test_id, expected, 
                       {alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe, 
                        alu_op1_oe, alu_bs_oe, alu_op1_sel_bus, 
                        alu_op1_sel_low, alu_op1_sel_zero, alu_op2_sel_zero,
                        alu_op2_sel_bus, alu_op2_sel_lq, alu_sel_op2_neg,
                        alu_sel_op2_high, alu_core_R, alu_core_V, 
                        alu_core_S});
            end
        end
    endtask
    
    // Task to test individual output enable signals
    task test_output_enables;
        integer i;
        reg [16:0] stim;
        reg [16:0] exp;
        begin
            // Test each output enable signal individually
            for (i = 0; i < 6; i++) begin
                stim = 17'b0;
                exp = 17'b0;
                stim[i] = 1'b0;
                exp[i] = 1'b0;
                check_all(stim, exp, i*2);
                
                stim = 17'b0;
                exp = 17'b0;
                stim[i] = 1'b1;
                exp[i] = 1'b1;
                check_all(stim, exp, i*2+1);
            end
        end
    endtask
    
    // Task to test operand select signals
    task test_operand_selects;
        integer i;
        reg [16:0] stim;
        reg [16:0] exp;
        begin
            // Test each operand select signal individually
            for (i = 6; i < 14; i++) begin
                stim = 17'b0;
                exp = 17'b0;
                stim[i] = 1'b0;
                exp[i] = 1'b0;
                check_all(stim, exp, 100 + (i-6)*2);
                
                stim = 17'b0;
                exp = 17'b0;
                stim[i] = 1'b1;
                exp[i] = 1'b1;
                check_all(stim, exp, 100 + (i-6)*2 + 1);
            end
        end
    endtask
    
    // Task to test core flags
    task test_core_flags;
        integer i;
        reg [16:0] stim;
        reg [16:0] exp;
        begin
            // Test each core flag individually
            for (i = 14; i < 17; i++) begin
                stim = 17'b0;
                exp = 17'b0;
                stim[i] = 1'b0;
                exp[i] = 1'b0;
                check_all(stim, exp, 200 + (i-14)*2);
                
                stim = 17'b0;
                exp = 17'b0;
                stim[i] = 1'b1;
                exp[i] = 1'b1;
                check_all(stim, exp, 200 + (i-14)*2 + 1);
            end
        end
    endtask
    
    // Task to test all-low pattern
    task test_all_low;
        begin
            check_all(17'b0, 17'b0, 300);
        end
    endtask
    
    // Task to test all-high pattern
    task test_all_high;
        begin
            check_all(17'h1FFFF, 17'h1FFFF, 301);
        end
    endtask
    
    // Task to test alternating patterns
    task test_alternating;
        reg [16:0] stim;
        reg [16:0] exp;
        begin
            // Pattern 0: 10101010101010101
            stim = 17'b10101010101010101;
            exp = stim;
            check_all(stim, exp, 302);
            
            // Pattern 1: 01010101010101010
            stim = 17'b01010101010101010;
            exp = stim;
            check_all(stim, exp, 303);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        {ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe, 
         ctl_alu_op1_oe, ctl_alu_bs_oe, ctl_alu_op1_sel_bus, 
         ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero, ctl_alu_op2_sel_zero,
         ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq, ctl_alu_sel_op2_neg,
         ctl_alu_sel_op2_high, ctl_alu_core_R, ctl_alu_core_V, 
         ctl_alu_core_S} = 17'b0;
        
        #1;
        
        // Test output enables [REQ_OUTPUT_ENABLES]
        test_output_enables;
        
        // Test operand selects [REQ_OPERAND_SELECTS]
        test_operand_selects;
        
        // Test core flags [REQ_CORE_FLAGS]
        test_core_flags;
        
        // Test all-low pattern [REQ_OUTPUT_ENABLES][REQ_OPERAND_SELECTS][REQ_CORE_FLAGS]
        test_all_low;
        
        // Test all-high pattern [REQ_OUTPUT_ENABLES][REQ_OPERAND_SELECTS][REQ_CORE_FLAGS]
        test_all_high;
        
        // Test alternating patterns [REQ_OUTPUT_ENABLES][REQ_OPERAND_SELECTS][REQ_CORE_FLAGS]
        test_alternating;
        
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
