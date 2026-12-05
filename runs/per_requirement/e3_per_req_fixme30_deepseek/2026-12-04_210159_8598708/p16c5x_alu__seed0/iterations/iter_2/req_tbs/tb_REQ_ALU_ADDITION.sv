`timescale 1ns/1ps

module tb_REQ_ALU_ADDITION;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    logic [7:0] W;
    logic Z, DC, C;
    
    // Testbench control
    integer errors = 0;
    
    // DUT instantiation
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to apply reset
    task apply_reset();
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        @(posedge Clk);
        #1;
        Rst = 0;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to initialize W register through DUT operation
    // Use a simple move operation: W = DI
    // Based on spec: A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0, C_In=0
    // ALU_Op bits: [11:8] control, [7:0] operation
    // For W write: bit0=1, bit1=0, bit2=0, bit3=0
    // This is a placeholder - actual opcode depends on DUT implementation
    task init_w(input [7:0] value);
        CE = 1;
        WE_PSW = 0;
        DI = value;
        KI = 8'h00;
        ALU_Op = 12'h001; // Assume this writes W = DI
        @(posedge Clk);
        #1;
        CE = 0;
    endtask
    
    // Task to perform addition operation
    // ALU_Op bits: [11:8] control, [7:0] operation
    // For addition: ALU_Op = 12'h001 (assuming bit 0 selects add)
    // A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0, C_In=0
    task perform_add(input [7:0] a_val, input [7:0] b_val, input cin, input [1:0] scenario);
        reg [8:0] sum_temp;
        reg [7:0] expected_X;
        reg expected_C3, expected_C7;
        reg [7:0] expected_DO;
        reg expected_Z, expected_DC, expected_C;
        
        // Set up inputs
        CE = 1;
        WE_PSW = 1;
        DI = a_val;
        KI = b_val;
        
        // Configure ALU_Op for addition
        // Assuming: bit0=add, bit1=carry_in, bits[3:2]=A_Sel, bits[5:4]=B_Sel, bit6=B_Inv
        // For simplicity, use direct control: A=KI, B=W, no invert, carry_in=cin
        ALU_Op = 12'h001 | (cin ? 12'h002 : 12'h000);
        
        // Apply stimulus
        @(posedge Clk);
        #1;
        
        // Calculate expected results
        sum_temp = a_val + b_val + cin;
        expected_X = sum_temp[7:0];
        expected_C7 = sum_temp[8];
        expected_C3 = (a_val[3:0] + b_val[3:0] + cin) > 4'hF;
        
        // Check X (via DO output)
        if (DO !== expected_X) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] Scenario %0d: X mismatch. Expected %02h, got %02h", scenario, expected_X, DO);
        end
        
        // Check C7 (carry flag)
        if (C !== expected_C7) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] Scenario %0d: C7 mismatch. Expected %0b, got %0b", scenario, expected_C7, C);
        end
        
        // Check C3 (digit carry flag)
        if (DC !== expected_C3) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] Scenario %0d: C3 mismatch. Expected %0b, got %0b", scenario, expected_C3, DC);
        end
        
        // Check Z flag
        expected_Z = (expected_X == 8'h00);
        if (Z !== expected_Z) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] Scenario %0d: Z flag mismatch. Expected %0b, got %0b", scenario, expected_Z, Z);
        end
        
        // Check Z_Tst
        if (Z_Tst !== expected_Z) begin
            $fatal(1, "FAIL: [REQ_ALU_ADDITION] Scenario %0d: Z_Tst mismatch. Expected %0b, got %0b", scenario, expected_Z, Z_Tst);
        end
        
        CE = 0;
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        apply_reset();
        
        // Initialize W register through DUT operation
        init_w(8'h00);
        
        // Scenario 1: lower_nibble_add - simple addition without carry
        // A=0x05, B=0x03, cin=0 -> X=0x08, C3=0, C7=0
        perform_add(8'h05, 8'h03, 1'b0, 1);
        
        // Scenario 2: lower_nibble_carry - addition causing lower nibble carry
        // A=0x0F, B=0x01, cin=0 -> X=0x10, C3=1, C7=0
        perform_add(8'h0F, 8'h01, 1'b0, 2);
        
        // Scenario 3: upper_nibble_add - addition with upper nibble result
        // A=0x30, B=0x20, cin=0 -> X=0x50, C3=0, C7=0
        perform_add(8'h30, 8'h20, 1'b0, 3);
        
        // Scenario 4: upper_nibble_carry - addition causing upper nibble carry
        // A=0xF0, B=0x10, cin=0 -> X=0x00, C3=0, C7=1
        perform_add(8'hF0, 8'h10, 1'b0, 4);
        
        // Scenario 5: carry_in_set - addition with carry-in
        // A=0x01, B=0x01, cin=1 -> X=0x03, C3=0, C7=0
        perform_add(8'h01, 8'h01, 1'b1, 5);
        
        // Additional edge cases
        // Max values with carry-in
        // A=0xFF, B=0xFF, cin=1 -> X=0xFF, C3=1, C7=1
        perform_add(8'hFF, 8'hFF, 1'b1, 6);
        
        // Zero result
        // A=0x00, B=0x00, cin=0 -> X=0x00, C3=0, C7=0, Z=1
        perform_add(8'h00, 8'h00, 1'b0, 7);
        
        // Lower nibble only carry, upper nibble no carry
        // A=0x0F, B=0x0F, cin=0 -> X=0x1E, C3=1, C7=0
        perform_add(8'h0F, 8'h0F, 1'b0, 8);
        
        // Upper nibble only carry, lower nibble no carry
        // A=0xF0, B=0xF0, cin=0 -> X=0xE0, C3=0, C7=1
        perform_add(8'hF0, 8'hF0, 1'b0, 9);
        
        // Both nibbles carry
        // A=0xFF, B=0x01, cin=0 -> X=0x00, C3=1, C7=1
        perform_add(8'hFF, 8'h01, 1'b0, 10);
        
        // Carry-in causing lower nibble carry
        // A=0x0F, B=0x00, cin=1 -> X=0x10, C3=1, C7=0
        perform_add(8'h0F, 8'h00, 1'b1, 11);
        
        // Carry-in causing upper nibble carry
        // A=0xF0, B=0x0F, cin=1 -> X=0x00, C3=1, C7=1
        perform_add(8'hF0, 8'h0F, 1'b1, 12);
        
        // All tests passed
        $display("PASS: [REQ_ALU_ADDITION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ALU_ADDITION] Testbench timeout");
    end

endmodule
