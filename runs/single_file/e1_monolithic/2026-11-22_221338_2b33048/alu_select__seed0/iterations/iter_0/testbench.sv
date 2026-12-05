module alu_select(
    input wire ctl_alu_oe,
    input wire ctl_alu_shift_oe,
    input wire ctl_alu_op2_oe,
    input wire ctl_alu_res_oe,
    input wire ctl_alu_op1_oe,
    input wire ctl_alu_bs_oe,
    input wire ctl_alu_op1_sel_bus,
    input wire ctl_alu_op1_sel_low,
    input wire ctl_alu_op1_sel_zero,
    input wire ctl_alu_op2_sel_zero,
    input wire ctl_alu_op2_sel_bus,
    input wire ctl_alu_op2_sel_lq,
    input wire ctl_alu_sel_op2_neg,
    input wire ctl_alu_sel_op2_high,
    input wire ctl_alu_core_R,
    input wire ctl_alu_core_V,
    input wire ctl_alu_core_S,
    output wire alu_oe,
    output wire alu_shift_oe,
    output wire alu_op2_oe,
    output wire alu_res_oe,
    output wire alu_op1_oe,
    output wire alu_bs_oe,
    output wire alu_op1_sel_bus,
    output wire alu_op1_sel_low,
    output wire alu_op1_sel_zero,
    output wire alu_op2_sel_zero,
    output wire alu_op2_sel_bus,
    output wire alu_op2_sel_lq,
    output wire alu_sel_op2_neg,
    output wire alu_sel_op2_high,
    output wire alu_core_R,
    output wire alu_core_V,
    output wire alu_core_S
);

    assign alu_oe = ctl_alu_oe;
    assign alu_shift_oe = ctl_alu_shift_oe;
    assign alu_op2_oe = ctl_alu_op2_oe;
    assign alu_res_oe = ctl_alu_res_oe;
    assign alu_op1_oe = ctl_alu_op1_oe;
    assign alu_bs_oe = ctl_alu_bs_oe;
    assign alu_op1_sel_bus = ctl_alu_op1_sel_bus;
    assign alu_op1_sel_low = ctl_alu_op1_sel_low;
    assign alu_op1_sel_zero = ctl_alu_op1_sel_zero;
    assign alu_op2_sel_zero = ctl_alu_op2_sel_zero;
    assign alu_op2_sel_bus = ctl_alu_op2_sel_bus;
    assign alu_op2_sel_lq = ctl_alu_op2_sel_lq;
    assign alu_sel_op2_neg = ctl_alu_sel_op2_neg;
    assign alu_sel_op2_high = ctl_alu_sel_op2_high;
    assign alu_core_R = ctl_alu_core_R;
    assign alu_core_V = ctl_alu_core_V;
    assign alu_core_S = ctl_alu_core_S;

endmodule

module tb_alu_select;
    // Inputs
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

    // Outputs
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

    // Instantiate the Unit Under Test (UUT)
    alu_select uut (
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

    // Test procedure
    initial begin
        // Initialize Inputs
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

        // Wait for global reset
        #10;

        // Test all combinations of inputs
        repeat (2) begin
            ctl_alu_oe = ~ctl_alu_oe;
            repeat (2) begin
                ctl_alu_shift_oe = ~ctl_alu_shift_oe;
                repeat (2) begin
                    ctl_alu_op2_oe = ~ctl_alu_op2_oe;
                    repeat (2) begin
                        ctl_alu_res_oe = ~ctl_alu_res_oe;
                        repeat (2) begin
                            ctl_alu_op1_oe = ~ctl_alu_op1_oe;
                            repeat (2) begin
                                ctl_alu_bs_oe = ~ctl_alu_bs_oe;
                                repeat (2) begin
                                    ctl_alu_op1_sel_bus = ~ctl_alu_op1_sel_bus;
                                    repeat (2) begin
                                        ctl_alu_op1_sel_low = ~ctl_alu_op1_sel_low;
                                        repeat (2) begin
                                            ctl_alu_op1_sel_zero = ~ctl_alu_op1_sel_zero;
                                            repeat (2) begin
                                                ctl_alu_op2_sel_zero = ~ctl_alu_op2_sel_zero;
                                                repeat (2) begin
                                                    ctl_alu_op2_sel_bus = ~ctl_alu_op2_sel_bus;
                                                    repeat (2) begin
                                                        ctl_alu_op2_sel_lq = ~ctl_alu_op2_sel_lq;
                                                        repeat (2) begin
                                                            ctl_alu_sel_op2_neg = ~ctl_alu_sel_op2_neg;
                                                            repeat (2) begin
                                                                ctl_alu_sel_op2_high = ~ctl_alu_sel_op2_high;
                                                                repeat (2) begin
                                                                    ctl_alu_core_R = ~ctl_alu_core_R;
                                                                    repeat (2) begin
                                                                        ctl_alu_core_V = ~ctl_alu_core_V;
                                                                        repeat (2) begin
                                                                            ctl_alu_core_S = ~ctl_alu_core_S;
                                                                            #1;
                                                                            // Check outputs
                                                                            if (alu_oe !== ctl_alu_oe) $fatal(1, "FAIL: alu_oe mismatch");
                                                                            if (alu_shift_oe !== ctl_alu_shift_oe) $fatal(1, "FAIL: alu_shift_oe mismatch");
                                                                            if (alu_op2_oe !== ctl_alu_op2_oe) $fatal(1, "FAIL: alu_op2_oe mismatch");
                                                                            if (alu_res_oe !== ctl_alu_res_oe) $fatal(1, "FAIL: alu_res_oe mismatch");
                                                                            if (alu_op1_oe !== ctl_alu_op1_oe) $fatal(1, "FAIL: alu_op1_oe mismatch");
                                                                            if (alu_bs_oe !== ctl_alu_bs_oe) $fatal(1, "FAIL: alu_bs_oe mismatch");
                                                                            if (alu_op1_sel_bus !== ctl_alu_op1_sel_bus) $fatal(1, "FAIL: alu_op1_sel_bus mismatch");
                                                                            if (alu_op1_sel_low !== ctl_alu_op1_sel_low) $fatal(1, "FAIL: alu_op1_sel_low mismatch");
                                                                            if (alu_op1_sel_zero !== ctl_alu_op1_sel_zero) $fatal(1, "FAIL: alu_op1_sel_zero mismatch");
                                                                            if (alu_op2_sel_zero !== ctl_alu_op2_sel_zero) $fatal(1, "FAIL: alu_op2_sel_zero mismatch");
                                                                            if (alu_op2_sel_bus !== ctl_alu_op2_sel_bus) $fatal(1, "FAIL: alu_op2_sel_bus mismatch");
                                                                            if (alu_op2_sel_lq !== ctl_alu_op2_sel_lq) $fatal(1, "FAIL: alu_op2_sel_lq mismatch");
                                                                            if (alu_sel_op2_neg !== ctl_alu_sel_op2_neg) $fatal(1, "FAIL: alu_sel_op2_neg mismatch");
                                                                            if (alu_sel_op2_high !== ctl_alu_sel_op2_high) $fatal(1, "FAIL: alu_sel_op2_high mismatch");
                                                                            if (alu_core_R !== ctl_alu_core_R) $fatal(1, "FAIL: alu_core_R mismatch");
                                                                            if (alu_core_V !== ctl_alu_core_V) $fatal(1, "FAIL: alu_core_V mismatch");
                                                                            if (alu_core_S !== ctl_alu_core_S) $fatal(1, "FAIL: alu_core_S mismatch");
                                                                        end
                                                                    end
                                                                end
                                                            end
                                                        end
                                                    end
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
