`timescale 1ns/1ps

module tb_REQ_OPERAND_SELECTS;
    // DUT interface signals
    logic ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe;
    logic ctl_alu_op1_oe, ctl_alu_bs_oe;
    logic ctl_alu_op1_sel_bus, ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero;
    logic ctl_alu_op2_sel_zero, ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq;
    logic ctl_alu_sel_op2_neg, ctl_alu_sel_op2_high;
    logic ctl_alu_core_R, ctl_alu_core_V, ctl_alu_core_S;
    
    logic alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe;
    logic alu_op1_oe, alu_bs_oe;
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
    
    // Task to apply stimulus and check outputs
    task automatic check_operand_selects(
        input logic op1_bus, op1_low, op1_zero,
        input logic op2_zero, op2_bus, op2_lq,
        input logic op2_neg, op2_high,
        input string scenario_name
    );
        // Set all operand select inputs
        ctl_alu_op1_sel_bus = op1_bus;
        ctl_alu_op1_sel_low = op1_low;
        ctl_alu_op1_sel_zero = op1_zero;
        ctl_alu_op2_sel_zero = op2_zero;
        ctl_alu_op2_sel_bus = op2_bus;
        ctl_alu_op2_sel_lq = op2_lq;
        ctl_alu_sel_op2_neg = op2_neg;
        ctl_alu_sel_op2_high = op2_high;
        
        // Set other inputs to known values
        ctl_alu_oe = 0;
        ctl_alu_shift_oe = 0;
        ctl_alu_op2_oe = 0;
        ctl_alu_res_oe = 0;
        ctl_alu_op1_oe = 0;
        ctl_alu_bs_oe = 0;
        ctl_alu_core_R = 0;
        ctl_alu_core_V = 0;
        ctl_alu_core_S = 0;
        
        #1; // Allow combinational logic to settle
        
        // Check operand 1 selects
        if (alu_op1_sel_bus !== op1_bus)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op1_sel_bus mismatch (expected %0b, got %0b)", scenario_name, op1_bus, alu_op1_sel_bus);
        if (alu_op1_sel_low !== op1_low)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op1_sel_low mismatch (expected %0b, got %0b)", scenario_name, op1_low, alu_op1_sel_low);
        if (alu_op1_sel_zero !== op1_zero)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op1_sel_zero mismatch (expected %0b, got %0b)", scenario_name, op1_zero, alu_op1_sel_zero);
        
        // Check operand 2 selects
        if (alu_op2_sel_zero !== op2_zero)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op2_sel_zero mismatch (expected %0b, got %0b)", scenario_name, op2_zero, alu_op2_sel_zero);
        if (alu_op2_sel_bus !== op2_bus)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op2_sel_bus mismatch (expected %0b, got %0b)", scenario_name, op2_bus, alu_op2_sel_bus);
        if (alu_op2_sel_lq !== op2_lq)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op2_sel_lq mismatch (expected %0b, got %0b)", scenario_name, op2_lq, alu_op2_sel_lq);
        
        // Check operand 2 modifiers
        if (alu_sel_op2_neg !== op2_neg)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_sel_op2_neg mismatch (expected %0b, got %0b)", scenario_name, op2_neg, alu_sel_op2_neg);
        if (alu_sel_op2_high !== op2_high)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_sel_op2_high mismatch (expected %0b, got %0b)", scenario_name, op2_high, alu_sel_op2_high);
    endtask
    
    // Task to check all other outputs remain unchanged (0 in our test)
    task automatic check_other_outputs_zero(input string scenario_name);
        if (alu_oe !== 0)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_oe mismatch (expected 0, got %0b)", scenario_name, alu_oe);
        if (alu_shift_oe !== 0)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_shift_oe mismatch (expected 0, got %0b)", scenario_name, alu_shift_oe);
        if (alu_op2_oe !== 0)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op2_oe mismatch (expected 0, got %0b)", scenario_name, alu_op2_oe);
        if (alu_res_oe !== 0)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_res_oe mismatch (expected 0, got %0b)", scenario_name, alu_res_oe);
        if (alu_op1_oe !== 0)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_op1_oe mismatch (expected 0, got %0b)", scenario_name, alu_op1_oe);
        if (alu_bs_oe !== 0)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_bs_oe mismatch (expected 0, got %0b)", scenario_name, alu_bs_oe);
        if (alu_core_R !== 0)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_core_R mismatch (expected 0, got %0b)", scenario_name, alu_core_R);
        if (alu_core_V !== 0)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_core_V mismatch (expected 0, got %0b)", scenario_name, alu_core_V);
        if (alu_core_S !== 0)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s: alu_core_S mismatch (expected 0, got %0b)", scenario_name, alu_core_S);
    endtask
    
    initial begin
        // Test individual signal scenarios
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "alu_op1_sel_bus_0");
        check_other_outputs_zero("alu_op1_sel_bus_0");
        
        check_operand_selects(1, 0, 0, 0, 0, 0, 0, 0, "alu_op1_sel_bus_1");
        check_other_outputs_zero("alu_op1_sel_bus_1");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "alu_op1_sel_low_0");
        check_other_outputs_zero("alu_op1_sel_low_0");
        
        check_operand_selects(0, 1, 0, 0, 0, 0, 0, 0, "alu_op1_sel_low_1");
        check_other_outputs_zero("alu_op1_sel_low_1");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "alu_op1_sel_zero_0");
        check_other_outputs_zero("alu_op1_sel_zero_0");
        
        check_operand_selects(0, 0, 1, 0, 0, 0, 0, 0, "alu_op1_sel_zero_1");
        check_other_outputs_zero("alu_op1_sel_zero_1");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "alu_op2_sel_zero_0");
        check_other_outputs_zero("alu_op2_sel_zero_0");
        
        check_operand_selects(0, 0, 0, 1, 0, 0, 0, 0, "alu_op2_sel_zero_1");
        check_other_outputs_zero("alu_op2_sel_zero_1");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "alu_op2_sel_bus_0");
        check_other_outputs_zero("alu_op2_sel_bus_0");
        
        check_operand_selects(0, 0, 0, 0, 1, 0, 0, 0, "alu_op2_sel_bus_1");
        check_other_outputs_zero("alu_op2_sel_bus_1");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "alu_op2_sel_lq_0");
        check_other_outputs_zero("alu_op2_sel_lq_0");
        
        check_operand_selects(0, 0, 0, 0, 0, 1, 0, 0, "alu_op2_sel_lq_1");
        check_other_outputs_zero("alu_op2_sel_lq_1");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "alu_sel_op2_neg_0");
        check_other_outputs_zero("alu_sel_op2_neg_0");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 1, 0, "alu_sel_op2_neg_1");
        check_other_outputs_zero("alu_sel_op2_neg_1");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "alu_sel_op2_high_0");
        check_other_outputs_zero("alu_sel_op2_high_0");
        
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 1, "alu_sel_op2_high_1");
        check_other_outputs_zero("alu_sel_op2_high_1");
        
        // Test all low (all zeros)
        check_operand_selects(0, 0, 0, 0, 0, 0, 0, 0, "all_low");
        check_other_outputs_zero("all_low");
        
        // Test all high (all ones)
        check_operand_selects(1, 1, 1, 1, 1, 1, 1, 1, "all_high");
        check_other_outputs_zero("all_high");
        
        // Test alternating patterns
        check_operand_selects(1, 0, 1, 0, 1, 0, 1, 0, "alternating_0");
        check_other_outputs_zero("alternating_0");
        
        check_operand_selects(0, 1, 0, 1, 0, 1, 0, 1, "alternating_1");
        check_other_outputs_zero("alternating_1");
        
        $display("PASS: [REQ_OPERAND_SELECTS]");
        $finish;
    end

endmodule
