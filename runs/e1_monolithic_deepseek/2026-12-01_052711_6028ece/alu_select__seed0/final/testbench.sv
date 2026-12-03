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

// Task to apply stimulus and check outputs
task check_alu_select;
    input [16:0] ctl_inputs;  // 17 control inputs
    input [16:0] expected_outputs; // 17 expected outputs
    integer i;
    begin
        // Assign inputs
        {ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe,
         ctl_alu_op1_oe, ctl_alu_bs_oe, ctl_alu_op1_sel_bus,
         ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero, ctl_alu_op2_sel_zero,
         ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq, ctl_alu_sel_op2_neg,
         ctl_alu_sel_op2_high, ctl_alu_core_R, ctl_alu_core_V,
         ctl_alu_core_S} = ctl_inputs;
        
        #1; // Allow combinational logic to settle
        
        // Check outputs
        if ({alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe,
             alu_op1_oe, alu_bs_oe, alu_op1_sel_bus,
             alu_op1_sel_low, alu_op1_sel_zero, alu_op2_sel_zero,
             alu_op2_sel_bus, alu_op2_sel_lq, alu_sel_op2_neg,
             alu_sel_op2_high, alu_core_R, alu_core_V,
             alu_core_S} !== expected_outputs) begin
            $fatal(1, "FAIL: Output mismatch for input %h, expected %h, got %h",
                   ctl_inputs, expected_outputs,
                   {alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe,
                    alu_op1_oe, alu_bs_oe, alu_op1_sel_bus,
                    alu_op1_sel_low, alu_op1_sel_zero, alu_op2_sel_zero,
                    alu_op2_sel_bus, alu_op2_sel_lq, alu_sel_op2_neg,
                    alu_sel_op2_high, alu_core_R, alu_core_V,
                    alu_core_S});
        end
    end
endtask

// Main test sequence
initial begin
    // Test all zeros
    check_alu_select(17'h00000, 17'h00000);
    
    // Test all ones
    check_alu_select(17'h1FFFF, 17'h1FFFF);
    
    // Test individual bits (each control signal)
    for (int i = 0; i < 17; i++) begin
        check_alu_select(17'h1 << i, 17'h1 << i);
    end
    
    // Test random combinations
    check_alu_select(17'h0AAAA, 17'h0AAAA);
    check_alu_select(17'h15555, 17'h15555);
    check_alu_select(17'h0F0F0, 17'h0F0F0);
    check_alu_select(17'h0F0F1, 17'h0F0F1);
    check_alu_select(17'h0F0F2, 17'h0F0F2);
    check_alu_select(17'h0F0F4, 17'h0F0F4);
    check_alu_select(17'h0F0F8, 17'h0F0F8);
    check_alu_select(17'h0F0F0, 17'h0F0F0);
    check_alu_select(17'h0F0F0, 17'h0F0F0);
    
    // Test alternating patterns
    check_alu_select(17'h0AAAA, 17'h0AAAA);
    check_alu_select(17'h15555, 17'h15555);
    
    // Test specific corner cases
    check_alu_select(17'h10000, 17'h10000); // Only MSB
    check_alu_select(17'h00001, 17'h00001); // Only LSB
    check_alu_select(17'h0FFFF, 17'h0FFFF); // All but MSB
    check_alu_select(17'h10000, 17'h10000); // Only MSB again
    
    // Test with all output enables set
    check_alu_select(17'h0003F, 17'h0003F);
    
    // Test with all operand selects set
    check_alu_select(17'h00FC0, 17'h00FC0);
    
    // Test with all core signals set
    check_alu_select(17'h1E000, 17'h1E000);
    
    // Test with mixed signals
    check_alu_select(17'h12345, 17'h12345);
    check_alu_select(17'h0ABCD, 17'h0ABCD);
    check_alu_select(17'h0FEDC, 17'h0FEDC);
    
    // Test with all signals toggled
    check_alu_select(17'h1FFFF, 17'h1FFFF);
    check_alu_select(17'h00000, 17'h00000);
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
