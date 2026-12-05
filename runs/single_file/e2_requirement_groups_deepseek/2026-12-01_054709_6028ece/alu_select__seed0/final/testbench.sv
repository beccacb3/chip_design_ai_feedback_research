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

    // Task to apply stimulus and check outputs
    task check_outputs;
        input [16:0] ctl;
        input [16:0] expected;
        input [255:0] test_name;
        begin
            {ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe, 
             ctl_alu_op1_oe, ctl_alu_bs_oe, ctl_alu_op1_sel_bus, 
             ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero, ctl_alu_op2_sel_zero,
             ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq, ctl_alu_sel_op2_neg,
             ctl_alu_sel_op2_high, ctl_alu_core_R, ctl_alu_core_V, 
             ctl_alu_core_S} = ctl;
            #1;
            if ({alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe, 
                 alu_op1_oe, alu_bs_oe, alu_op1_sel_bus, 
                 alu_op1_sel_low, alu_op1_sel_zero, alu_op2_sel_zero,
                 alu_op2_sel_bus, alu_op2_sel_lq, alu_sel_op2_neg,
                 alu_sel_op2_high, alu_core_R, alu_core_V, 
                 alu_core_S} !== expected) begin
                $fatal(1, "FAIL: %s - Expected %h, got %h", test_name, expected, 
                       {alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe, 
                        alu_op1_oe, alu_bs_oe, alu_op1_sel_bus, 
                        alu_op1_sel_low, alu_op1_sel_zero, alu_op2_sel_zero,
                        alu_op2_sel_bus, alu_op2_sel_lq, alu_sel_op2_neg,
                        alu_sel_op2_high, alu_core_R, alu_core_V, 
                        alu_core_S});
            end
        end
    endtask

    initial begin
        // Initialize all inputs to 0
        {ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe, 
         ctl_alu_op1_oe, ctl_alu_bs_oe, ctl_alu_op1_sel_bus, 
         ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero, ctl_alu_op2_sel_zero,
         ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq, ctl_alu_sel_op2_neg,
         ctl_alu_sel_op2_high, ctl_alu_core_R, ctl_alu_core_V, 
         ctl_alu_core_S} = 17'b0;
        #1;

        // [REQ_OUTPUT_ENABLES] Individual output enable tests
        check_outputs(17'b00000000000000001, 17'b00000000000000001, "alu_oe_0");
        check_outputs(17'b00000000000000010, 17'b00000000000000010, "alu_shift_oe_0");
        check_outputs(17'b00000000000000100, 17'b00000000000000100, "alu_op2_oe_0");
        check_outputs(17'b00000000000001000, 17'b00000000000001000, "alu_res_oe_0");
        check_outputs(17'b00000000000010000, 17'b00000000000010000, "alu_op1_oe_0");
        check_outputs(17'b00000000000100000, 17'b00000000000100000, "alu_bs_oe_0");
        
        check_outputs(17'b00000000000000001, 17'b00000000000000001, "alu_oe_1");
        check_outputs(17'b00000000000000010, 17'b00000000000000010, "alu_shift_oe_1");
        check_outputs(17'b00000000000000100, 17'b00000000000000100, "alu_op2_oe_1");
        check_outputs(17'b00000000000001000, 17'b00000000000001000, "alu_res_oe_1");
        check_outputs(17'b00000000000010000, 17'b00000000000010000, "alu_op1_oe_1");
        check_outputs(17'b00000000000100000, 17'b00000000000100000, "alu_bs_oe_1");

        // [REQ_OPERAND_SELECTS] Individual operand select tests
        check_outputs(17'b00000000001000000, 17'b00000000001000000, "alu_op1_sel_bus_0");
        check_outputs(17'b00000000010000000, 17'b00000000010000000, "alu_op1_sel_low_0");
        check_outputs(17'b00000000100000000, 17'b00000000100000000, "alu_op1_sel_zero_0");
        check_outputs(17'b00000001000000000, 17'b00000001000000000, "alu_op2_sel_zero_0");
        check_outputs(17'b00000010000000000, 17'b00000010000000000, "alu_op2_sel_bus_0");
        check_outputs(17'b00000100000000000, 17'b00000100000000000, "alu_op2_sel_lq_0");
        check_outputs(17'b00001000000000000, 17'b00001000000000000, "alu_sel_op2_neg_0");
        check_outputs(17'b00010000000000000, 17'b00010000000000000, "alu_sel_op2_high_0");
        
        check_outputs(17'b00000000001000000, 17'b00000000001000000, "alu_op1_sel_bus_1");
        check_outputs(17'b00000000010000000, 17'b00000000010000000, "alu_op1_sel_low_1");
        check_outputs(17'b00000000100000000, 17'b00000000100000000, "alu_op1_sel_zero_1");
        check_outputs(17'b00000001000000000, 17'b00000001000000000, "alu_op2_sel_zero_1");
        check_outputs(17'b00000010000000000, 17'b00000010000000000, "alu_op2_sel_bus_1");
        check_outputs(17'b00000100000000000, 17'b00000100000000000, "alu_op2_sel_lq_1");
        check_outputs(17'b00001000000000000, 17'b00001000000000000, "alu_sel_op2_neg_1");
        check_outputs(17'b00010000000000000, 17'b00010000000000000, "alu_sel_op2_high_1");

        // [REQ_CORE_FLAGS] Individual core flag tests
        check_outputs(17'b00100000000000000, 17'b00100000000000000, "alu_core_r_0");
        check_outputs(17'b01000000000000000, 17'b01000000000000000, "alu_core_v_0");
        check_outputs(17'b10000000000000000, 17'b10000000000000000, "alu_core_s_0");
        
        check_outputs(17'b00100000000000000, 17'b00100000000000000, "alu_core_r_1");
        check_outputs(17'b01000000000000000, 17'b01000000000000000, "alu_core_v_1");
        check_outputs(17'b10000000000000000, 17'b10000000000000000, "alu_core_s_1");

        // All low
        check_outputs(17'b00000000000000000, 17'b00000000000000000, "all_low");

        // All high
        check_outputs(17'b11111111111111111, 17'b11111111111111111, "all_high");

        // Alternating patterns
        check_outputs(17'b10101010101010101, 17'b10101010101010101, "alternating_0");
        check_outputs(17'b01010101010101010, 17'b01010101010101010, "alternating_1");

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
