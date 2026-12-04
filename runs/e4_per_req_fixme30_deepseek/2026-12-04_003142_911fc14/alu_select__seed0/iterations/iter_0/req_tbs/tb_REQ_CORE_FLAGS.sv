`timescale 1ns/1ps

module tb_REQ_CORE_FLAGS;
    // DUT interface signals
    reg ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe;
    reg ctl_alu_op1_oe, ctl_alu_bs_oe;
    reg ctl_alu_op1_sel_bus, ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero;
    reg ctl_alu_op2_sel_zero, ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq;
    reg ctl_alu_sel_op2_neg, ctl_alu_sel_op2_high;
    reg ctl_alu_core_R, ctl_alu_core_V, ctl_alu_core_S;
    
    wire alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe, alu_op1_oe, alu_bs_oe;
    wire alu_op1_sel_bus, alu_op1_sel_low, alu_op1_sel_zero;
    wire alu_op2_sel_zero, alu_op2_sel_bus, alu_op2_sel_lq;
    wire alu_sel_op2_neg, alu_sel_op2_high;
    wire alu_core_R, alu_core_V, alu_core_S;
    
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
    
    // Task to check core flags
    task check_core_flags;
        input [2:0] expected;
        input string scenario;
        begin
            #1; // Allow combinational logic to settle
            if (alu_core_R !== expected[0])
                $fatal(1, "FAIL: [REQ_CORE_FLAGS] %s: alu_core_R expected %b, got %b", 
                       scenario, expected[0], alu_core_R);
            if (alu_core_V !== expected[1])
                $fatal(1, "FAIL: [REQ_CORE_FLAGS] %s: alu_core_V expected %b, got %b", 
                       scenario, expected[1], alu_core_V);
            if (alu_core_S !== expected[2])
                $fatal(1, "FAIL: [REQ_CORE_FLAGS] %s: alu_core_S expected %b, got %b", 
                       scenario, expected[2], alu_core_S);
        end
    endtask
    
    // Task to set all inputs and check
    task set_and_check;
        input [2:0] core_flags;
        input string scenario;
        begin
            // Set all other inputs to known values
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
            
            // Set core flags
            ctl_alu_core_R = core_flags[0];
            ctl_alu_core_V = core_flags[1];
            ctl_alu_core_S = core_flags[2];
            
            check_core_flags(core_flags, scenario);
        end
    endtask
    
    initial begin
        // Test scenario: alu_core_r_0
        set_and_check(3'b000, "alu_core_r_0");
        
        // Test scenario: alu_core_r_1
        set_and_check(3'b001, "alu_core_r_1");
        
        // Test scenario: alu_core_v_0
        set_and_check(3'b000, "alu_core_v_0");
        
        // Test scenario: alu_core_v_1
        set_and_check(3'b010, "alu_core_v_1");
        
        // Test scenario: alu_core_s_0
        set_and_check(3'b000, "alu_core_s_0");
        
        // Test scenario: alu_core_s_1
        set_and_check(3'b100, "alu_core_s_1");
        
        // Test scenario: all_low
        set_and_check(3'b000, "all_low");
        
        // Test scenario: all_high
        set_and_check(3'b111, "all_high");
        
        // Test scenario: alternating_0 (R=0, V=1, S=0)
        set_and_check(3'b010, "alternating_0");
        
        // Test scenario: alternating_1 (R=1, V=0, S=1)
        set_and_check(3'b101, "alternating_1");
        
        // All checks passed
        $display("PASS: [REQ_CORE_FLAGS]");
        $finish;
    end
    
endmodule
