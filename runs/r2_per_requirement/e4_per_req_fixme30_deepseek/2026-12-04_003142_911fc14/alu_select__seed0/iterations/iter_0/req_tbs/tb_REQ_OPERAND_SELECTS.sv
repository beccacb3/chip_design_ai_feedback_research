`timescale 1ns/1ps

module tb_REQ_OPERAND_SELECTS;
    // DUT signals
    logic ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe;
    logic ctl_alu_op1_oe, ctl_alu_bs_oe;
    logic ctl_alu_op1_sel_bus, ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero;
    logic ctl_alu_op2_sel_zero, ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq;
    logic ctl_alu_sel_op2_neg, ctl_alu_sel_op2_high;
    logic ctl_alu_core_R, ctl_alu_core_V, ctl_alu_core_S;
    
    logic alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe, alu_op1_oe, alu_bs_oe;
    logic alu_op1_sel_bus, alu_op1_sel_low, alu_op1_sel_zero;
    logic alu_op2_sel_zero, alu_op2_sel_bus, alu_op2_sel_lq;
    logic alu_sel_op2_neg, alu_sel_op2_high;
    logic alu_core_R, alu_core_V, alu_core_S;
    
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
    
    // Task to check all operand select outputs
    task check_operand_selects;
        input [15:0] expected;
        input string scenario;
        begin
            #1; // Allow combinational logic to settle
            if (alu_op1_sel_bus !== expected[0])
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op1_sel_bus mismatch (expected %0d, got %0d)", scenario, expected[0], alu_op1_sel_bus);
            if (alu_op1_sel_low !== expected[1])
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op1_sel_low mismatch (expected %0d, got %0d)", scenario, expected[1], alu_op1_sel_low);
            if (alu_op1_sel_zero !== expected[2])
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op1_sel_zero mismatch (expected %0d, got %0d)", scenario, expected[2], alu_op1_sel_zero);
            if (alu_op2_sel_zero !== expected[3])
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op2_sel_zero mismatch (expected %0d, got %0d)", scenario, expected[3], alu_op2_sel_zero);
            if (alu_op2_sel_bus !== expected[4])
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op2_sel_bus mismatch (expected %0d, got %0d)", scenario, expected[4], alu_op2_sel_bus);
            if (alu_op2_sel_lq !== expected[5])
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op2_sel_lq mismatch (expected %0d, got %0d)", scenario, expected[5], alu_op2_sel_lq);
            if (alu_sel_op2_neg !== expected[6])
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_sel_op2_neg mismatch (expected %0d, got %0d)", scenario, expected[6], alu_sel_op2_neg);
            if (alu_sel_op2_high !== expected[7])
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_sel_op2_high mismatch (expected %0d, got %0d)", scenario, expected[7], alu_sel_op2_high);
        end
    endtask
    
    // Task to set all operand select inputs
    task set_operand_selects;
        input [15:0] values;
        begin
            ctl_alu_op1_sel_bus = values[0];
            ctl_alu_op1_sel_low = values[1];
            ctl_alu_op1_sel_zero = values[2];
            ctl_alu_op2_sel_zero = values[3];
            ctl_alu_op2_sel_bus = values[4];
            ctl_alu_op2_sel_lq = values[5];
            ctl_alu_sel_op2_neg = values[6];
            ctl_alu_sel_op2_high = values[7];
        end
    endtask
    
    // Task to set all other control signals to known values
    task set_other_signals;
        begin
            ctl_alu_oe = 0;
            ctl_alu_shift_oe = 0;
            ctl_alu_op2_oe = 0;
            ctl_alu_res_oe = 0;
            ctl_alu_op1_oe = 0;
            ctl_alu_bs_oe = 0;
            ctl_alu_core_R = 0;
            ctl_alu_core_V = 0;
            ctl_alu_core_S = 0;
        end
    endtask
    
    // Task to check all other outputs are also forwarded correctly
    task check_other_outputs;
        begin
            #1;
            if (alu_oe !== ctl_alu_oe)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_oe mismatch");
            if (alu_shift_oe !== ctl_alu_shift_oe)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_shift_oe mismatch");
            if (alu_op2_oe !== ctl_alu_op2_oe)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op2_oe mismatch");
            if (alu_res_oe !== ctl_alu_res_oe)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_res_oe mismatch");
            if (alu_op1_oe !== ctl_alu_op1_oe)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op1_oe mismatch");
            if (alu_bs_oe !== ctl_alu_bs_oe)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_bs_oe mismatch");
            if (alu_core_R !== ctl_alu_core_R)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_core_R mismatch");
            if (alu_core_V !== ctl_alu_core_V)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_core_V mismatch");
            if (alu_core_S !== ctl_alu_core_S)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_core_S mismatch");
        end
    endtask
    
    initial begin
        // Initialize all signals
        set_other_signals();
        set_operand_selects(16'h0000);
        #1;
        
        // Test individual signal scenarios
        // alu_op1_sel_bus_0
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "alu_op1_sel_bus_0");
        
        // alu_op1_sel_bus_1
        set_operand_selects(16'h0001);
        check_operand_selects(16'h0001, "alu_op1_sel_bus_1");
        
        // alu_op1_sel_low_0
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "alu_op1_sel_low_0");
        
        // alu_op1_sel_low_1
        set_operand_selects(16'h0002);
        check_operand_selects(16'h0002, "alu_op1_sel_low_1");
        
        // alu_op1_sel_zero_0
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "alu_op1_sel_zero_0");
        
        // alu_op1_sel_zero_1
        set_operand_selects(16'h0004);
        check_operand_selects(16'h0004, "alu_op1_sel_zero_1");
        
        // alu_op2_sel_zero_0
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "alu_op2_sel_zero_0");
        
        // alu_op2_sel_zero_1
        set_operand_selects(16'h0008);
        check_operand_selects(16'h0008, "alu_op2_sel_zero_1");
        
        // alu_op2_sel_bus_0
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "alu_op2_sel_bus_0");
        
        // alu_op2_sel_bus_1
        set_operand_selects(16'h0010);
        check_operand_selects(16'h0010, "alu_op2_sel_bus_1");
        
        // alu_op2_sel_lq_0
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "alu_op2_sel_lq_0");
        
        // alu_op2_sel_lq_1
        set_operand_selects(16'h0020);
        check_operand_selects(16'h0020, "alu_op2_sel_lq_1");
        
        // alu_sel_op2_neg_0
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "alu_sel_op2_neg_0");
        
        // alu_sel_op2_neg_1
        set_operand_selects(16'h0040);
        check_operand_selects(16'h0040, "alu_sel_op2_neg_1");
        
        // alu_sel_op2_high_0
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "alu_sel_op2_high_0");
        
        // alu_sel_op2_high_1
        set_operand_selects(16'h0080);
        check_operand_selects(16'h0080, "alu_sel_op2_high_1");
        
        // all_low
        set_operand_selects(16'h0000);
        check_operand_selects(16'h0000, "all_low");
        
        // all_high
        set_operand_selects(16'h00FF);
        check_operand_selects(16'h00FF, "all_high");
        
        // alternating_0 (even bits set)
        set_operand_selects(16'h0055);
        check_operand_selects(16'h0055, "alternating_0");
        
        // alternating_1 (odd bits set)
        set_operand_selects(16'h00AA);
        check_operand_selects(16'h00AA, "alternating_1");
        
        // Check other outputs are also forwarded correctly
        // Set all other signals to 1 and verify
        ctl_alu_oe = 1;
        ctl_alu_shift_oe = 1;
        ctl_alu_op2_oe = 1;
        ctl_alu_res_oe = 1;
        ctl_alu_op1_oe = 1;
        ctl_alu_bs_oe = 1;
        ctl_alu_core_R = 1;
        ctl_alu_core_V = 1;
        ctl_alu_core_S = 1;
        check_other_outputs();
        
        // Set all other signals to 0 and verify
        set_other_signals();
        check_other_outputs();
        
        $display("PASS: [REQ_OPERAND_SELECTS]");
        $finish;
    end

endmodule
